#!/usr/bin/env python3
"""Cut the Cheester concept art into skeleton-ready parts.

The method, and why it is not simpler
-------------------------------------
Horizontal bands cannot cut real character art: the arms fuse into the torso at
the shoulders, so a band that clears the fist also decapitates the chest, and a
diagonal joint cannot be followed by a scanline at all.

This does what a rigger does by eye -- pour each joint outward from a seed and
stop where two pours meet. Distances are geodesic (measured through opaque pixels
only), so two arms hanging either side of the chest stay far apart even when
their bounding boxes overlap, and every seam lands on the shortest path across
the narrowest gap. That is the seam a rigger would cut.

The cape is the exception: it overlaps the body everywhere, so the watershed
would dissolve it into the legs. It is colour-distinct, so it is lifted out by
colour before the watershed runs and excluded from the body mask entirely.

Seeds are fractions of the character's bounding box, so a differently-proportioned
redraw only needs the table adjusted, not the code.

Output
------
  Assets/Mutants/Cheester/Cheester_Keyed.png   keyed, cropped, HD master
  Assets/Mutants/Cheester/Parts/*.png          one file per part
  Assets/Mutants/Cheester/Cheester_Rig.json    joints + z-order + pivot anchors
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage
from skimage.segmentation import watershed

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "Assets" / "Mutants" / "Cheester" / "Cheester_Base.png"
DIR = ROOT / "Assets" / "Mutants" / "Cheester"
PARTS = DIR / "Parts"

TARGET_H = 1536

# (part name, x_frac, y_frac, parent, z) -- z ascending draws back-to-front.
# Parent is the joint the part hangs off; the manifest turns this into bone
# transforms so the rig can be rebuilt from the JSON alone.
SEEDS = [
    ("head",        0.500, 0.070, "torso",      40),
    ("torso",       0.500, 0.400, "root",       20),
    ("hip",         0.500, 0.655, "root",       25),
    ("shoulder_l",  0.330, 0.225, "torso",      15),
    ("upper_arm_l", 0.240, 0.355, "shoulder_l", 50),
    ("forearm_l",   0.155, 0.535, "upper_arm_l",60),
    ("fist_l",      0.075, 0.645, "forearm_l",  70),
    ("shoulder_r",  0.670, 0.225, "torso",      15),
    ("upper_arm_r", 0.760, 0.355, "shoulder_r", 50),
    ("forearm_r",   0.845, 0.535, "upper_arm_r",60),
    ("fist_r",      0.925, 0.645, "forearm_r",  70),
    ("thigh_l",     0.420, 0.735, "hip",        30),
    ("shin_l",      0.405, 0.850, "thigh_l",    30),
    ("boot_l",      0.400, 0.960, "shin_l",     30),
    ("thigh_r",     0.580, 0.735, "hip",        31),
    ("shin_r",      0.595, 0.850, "thigh_r",    31),
    ("boot_r",      0.600, 0.960, "shin_r",     31),
]

CAPE_Z = 10     # behind everything
MIN_PART_PX = 1200


def chroma_key(img: Image.Image) -> Image.Image:
    """Drop the magenta studio background and despill the fringe."""
    a = np.asarray(img.convert("RGBA")).astype(np.int16)
    r, g, b = a[:, :, 0], a[:, :, 1], a[:, :, 2]
    lo = np.minimum(r, b)
    mask = (r > 110) & (g < 130) & (b > 110) & ((lo - g) > 40)
    mask |= (r > 180) & (b > 180) & (g < 90)
    despill = ((lo - g) > 12) & ~mask
    out = a.copy()
    out[:, :, 3] = np.where(mask, 0, 255)
    for c in (0, 2):
        out[:, :, c] = np.where(despill, np.minimum(out[:, :, c], out[:, :, 1] + 26), out[:, :, c])
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA")


def cape_mask(rgb: np.ndarray, opaque: np.ndarray) -> np.ndarray:
    """Isolate the crimson half-cape.

    Two things were needed to get this clean against the real art:

    * The colour test alone also catches dark plum creases on the shoulders, so
      it is intersected with a region of interest around the drape.
    * Cheese shadow is warm (blue collapses well below red), while the cape is a
      cool plum (blue sits close to red). `(r - b) < 36` is what separates the
      two; without it the mask eats every shadow in the body.

    Only the largest connected blob survives, so specks of dark outline
    elsewhere never become part of the cape.
    """
    r, g, b = rgb[:, :, 0], rgb[:, :, 1], rgb[:, :, 2]
    m = (opaque & (g < 70) & ((r - g) > 22) & (b > g + 6)
         & ((r - b) < 36) & (r > 18) & (r < 140))

    h, w = opaque.shape
    roi = np.zeros_like(opaque)
    roi[int(0.40 * h):int(0.80 * h), int(0.22 * w):int(0.45 * w)] = True
    roi = ndimage.binary_dilation(roi, np.ones((41, 41)))
    m &= roi

    lab, n = ndimage.label(m)
    if n == 0:
        return m
    sizes = ndimage.sum(m, lab, range(1, n + 1))
    biggest = int(np.argmax(sizes)) + 1
    m = ndimage.binary_closing(lab == biggest, np.ones((7, 7)))
    return ndimage.binary_fill_holes(m)


def snap(opaque: np.ndarray, x: int, y: int) -> tuple[int, int]:
    """Nearest opaque pixel, so a seed landing in a gap still plants."""
    if opaque[y, x]:
        return x, y
    ys, xs = np.where(opaque)
    j = int(np.argmin((xs - x) ** 2 + (ys - y) ** 2))
    return int(xs[j]), int(ys[j])


def main() -> int:
    if not SRC.exists():
        print(f"missing {SRC}", file=sys.stderr)
        return 1
    PARTS.mkdir(parents=True, exist_ok=True)

    keyed = chroma_key(Image.open(SRC).convert("RGBA"))
    bbox = keyed.split()[3].getbbox()
    if not bbox:
        print("key produced an empty image", file=sys.stderr)
        return 1
    keyed = keyed.crop(bbox)
    if keyed.height != TARGET_H:
        s = TARGET_H / keyed.height
        keyed = keyed.resize((max(1, int(keyed.width * s)), TARGET_H), Image.LANCZOS)
    keyed.save(DIR / "Cheester_Keyed.png")

    arr = np.asarray(keyed)
    opaque = arr[:, :, 3] > 128
    body = ndimage.binary_fill_holes(opaque)
    H, W = body.shape
    print(f"character {W}x{H}  opaque={int(opaque.sum()):,}")

    # --- 1. lift the cape out before the watershed sees it -----------------
    cape = cape_mask(arr[:, :, :3].astype(np.int16), body)
    cape = ndimage.binary_fill_holes(cape)
    print(f"cape: {int(cape.sum()):,} px ({100*cape.sum()/body.sum():.1f}% of body)")
    body_no_cape = body & ~cape
    # Any island the cape subtraction cut off rejoins the nearest limb.
    body_no_cape = ndimage.binary_fill_holes(body_no_cape)
    lab, n = ndimage.label(body_no_cape)
    if n > 1:
        sizes = ndimage.sum(body_no_cape, lab, range(1, n + 1))
        biggest = int(np.argmax(sizes)) + 1
        orphans = body_no_cape & (lab != biggest)
        if orphans.sum() < body.sum() * 0.02:
            body_no_cape = body_no_cape | orphans

    # --- 2. geodesic watershed for the skeleton parts ----------------------
    markers = np.zeros((H, W), dtype=np.int32)
    placed = []
    for idx, (name, xf, yf, _p, _z) in enumerate(SEEDS, start=1):
        x, y = snap(body_no_cape, int(xf * (W - 1)), int(yf * (H - 1)))
        markers[y, x] = idx
        placed.append((name, idx, x, y))

    labels = watershed(np.zeros((H, W), dtype=np.float32), markers, mask=body_no_cape)

    # A limb the cape drapes over now has a cape-shaped bite out of it. The cape
    # is a separate object drawn on its own z, so the limb underneath must stay
    # whole: run a second pass over the full body and donate each cape pixel to
    # whichever limb owns it there. Without this the drape's silhouette is baked
    # into the thigh and shows the moment the cape swings.
    labels_full = watershed(np.zeros((H, W), dtype=np.float32), markers, mask=body)
    print(f"seeds placed: {len(placed)}/{len(SEEDS)}")

    written = []
    for name, idx, sx, sy in placed:
        m = (labels == idx) | (cape & (labels_full == idx))
        m = ndimage.binary_fill_holes(m) & body
        if m.sum() < MIN_PART_PX:
            print(f"  !! {name}: {int(m.sum())} px, below {MIN_PART_PX}, skipped")
            continue
        part = arr.copy()
        part[:, :, 3] = np.where(m, arr[:, :, 3], 0)
        img = Image.fromarray(part, "RGBA")
        img = img.crop(img.split()[3].getbbox())
        img.save(PARTS / f"cheester_{name}.png")
        written.append((name, img, sx, sy))

    if cape.sum() > MIN_PART_PX:
        part = arr.copy()
        part[:, :, 3] = np.where(cape, arr[:, :, 3], 0)
        img = Image.fromarray(part, "RGBA")
        img = img.crop(img.split()[3].getbbox())
        img.save(PARTS / "cheester_cape.png")
        ys, xs = np.where(cape)
        written.append(("cape", img, int(xs.mean()), int(ys.mean())))

    # --- 3. manifest: joints, pivots, z-order ------------------------------
    by_name = {n: (img, sx, sy) for n, img, sx, sy in written}
    joints = {}
    for name, xf, yf, parent, z in SEEDS:
        if name not in by_name:
            continue
        img, sx, sy = by_name[name]
        # The pivot is the joint the part rotates about, expressed in the part's
        # own cropped pixels. Derived by locating the part's bbox in the master.
        part = Image.open(PARTS / f"cheester_{name}.png")
        px, py = _bbox_origin(arr, name, labels, SEEDS)
        joints[name] = {
            "image": f"Parts/cheester_{name}.png",
            "parent": parent,
            "z": z,
            "size": [part.width, part.height],
            # pivot = joint position minus the part's own bbox origin
            "pivot": [int(sx - px), int(sy - py)],
            "joint_in_master": [int(sx), int(sy)],
        }
    if "cape" in by_name:
        img, sx, sy = by_name["cape"]
        cb = img.split()[3].getbbox()
        joints["cape"] = {
            "image": "Parts/cheester_cape.png",
            "parent": "torso",
            "z": CAPE_Z,
            "size": [img.width, img.height],
            "pivot": [img.width // 2, 0],
            "joint_in_master": [int(sx), int(sy)],
        }

    manifest = {
        "name": "Cheester",
        "master": "Cheester_Keyed.png",
        "master_size": [W, H],
        "z_order_note": "draw ascending",
        "parts": joints,
    }
    (DIR / "Cheester_Rig.json").write_text(json.dumps(manifest, indent=2) + "\n")

    print(f"\n{len(written)} parts + manifest written:")
    for name, img, _sx, _sy in sorted(written, key=lambda t: -t[1].width * t[1].height):
        print(f"  {name:14s} {img.width:4d}x{img.height:<4d}")
    return 0


def _bbox_origin(arr: np.ndarray, name: str, labels: np.ndarray, seeds) -> tuple[int, int]:
    """Top-left of a part's bounding box in master coordinates."""
    idx = next((i for i, s in enumerate(seeds, start=1) if s[0] == name), None)
    if idx is None:
        return 0, 0
    ys, xs = np.where(labels == idx)
    if len(xs) == 0:
        return 0, 0
    return int(xs.min()), int(ys.min())


if __name__ == "__main__":
    sys.exit(main())
