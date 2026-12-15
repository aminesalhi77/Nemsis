#!/usr/bin/env python3
"""Cut the Djinn keyed image into parts and build its skinned rig data.

Inputs:  Assets/Mutants/Djinn/Djinn_Keyed.png
Outputs: Assets/Mutants/Djinn/Parts/<part>.png      (one PNG per part)
         Assets/Mutants/Djinn/Rig/djinn_rig.json    (bones, parts, skinned meshes)
         Assets/Mutants/Djinn/Parts/parts_labels_review.png (colour check)

Run with the venv that has pillow, numpy and scipy:
    /tmp/djinn-venv/bin/python Tools/djinn/build_djinn_rig.py
All coordinates are in Djinn_Keyed.png pixels; the origin is its top-left corner.
"""
import json
import os

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
from scipy.spatial import Delaunay
from skimage.filters import sobel
from skimage.segmentation import watershed

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
DJINN = os.path.join(ROOT, "Assets", "Mutants", "Djinn")
SRC = os.path.join(DJINN, "Djinn_Keyed.png")
PARTS_DIR = os.path.join(DJINN, "Parts")
RIG_DIR = os.path.join(DJINN, "Rig")

# Hand-placed part regions, in priority order (earlier wins on overlap).
REGIONS = [
    ("wind", [(370, 126), (462, 126), (462, 222), (370, 222)]),
    ("hand_l", [(116, 360), (174, 360), (174, 412), (142, 430), (114, 408)]),
    ("hand_r", [(394, 220), (460, 234), (444, 270), (400, 264)]),
    ("foot_l", [(118, 640), (172, 640), (178, 702), (140, 718), (116, 690)]),
    ("foot_r", [(226, 628), (284, 628), (298, 664), (268, 682), (228, 668)]),
    ("head", [(176, 38), (215, 10), (256, 16), (287, 48), (294, 96), (284, 130), (250, 144), (214, 142), (188, 124), (176, 90), (174, 60)]),
    ("sash", [(158, 286), (308, 286), (312, 342), (304, 430), (262, 454), (190, 444), (158, 412), (162, 350)]),
    ("arm_l", [(164, 158), (194, 168), (186, 300), (174, 372), (150, 402), (122, 394), (116, 340), (130, 280), (146, 198)]),
    ("arm_r", [(260, 158), (302, 170), (342, 218), (394, 238), (442, 232), (458, 250), (430, 262), (370, 262), (330, 274), (304, 314), (274, 304), (266, 232)]),
    ("leg_l", [(130, 430), (194, 430), (204, 520), (198, 602), (194, 652), (160, 662), (132, 630), (120, 520)]),
    ("leg_r", [(202, 430), (270, 430), (274, 520), (264, 602), (252, 642), (222, 642), (204, 602), (198, 520)]),
    ("tail_l", [(8, 488), (120, 468), (182, 520), (188, 602), (162, 642), (110, 642), (68, 614), (28, 600), (12, 560)]),
    ("tail_r", [(248, 528), (332, 518), (338, 582), (302, 628), (260, 626), (238, 602)]),
    ("smoke", [(118, 400), (302, 400), (312, 460), (262, 522), (180, 522), (128, 472)]),
    ("torso", [(192, 134), (262, 134), (302, 160), (308, 226), (302, 294), (266, 304), (200, 304), (162, 290), (158, 222), (168, 160)]),
]

# Rigid parts: the part PNG is placed under a bone and rotated with it.
RIGID = {
    "head": "neck",
    "hand_l": "wrist_l",
    "hand_r": "wrist_r",
    "foot_l": "ankle_l",
    "foot_r": "ankle_r",
    "sash": "hip",
    "wind": "wrist_r",
    "tail_l": "hip",
    "tail_r": "hip",
    "smoke": "hip",
}

# Skinned parts: a triangle mesh whose vertices take weights from these bones.
SKINNED = {
    "torso": ["spine", "neck", "shoulder_l", "shoulder_r", "hip"],
    "arm_l": ["shoulder_l", "elbow_l", "wrist_l", "spine"],
    "arm_r": ["shoulder_r", "elbow_r", "wrist_r", "spine"],
    "leg_l": ["hip_l", "knee_l", "ankle_l", "hip"],
    "leg_r": ["hip_r", "knee_r", "ankle_r", "hip"],
}

# Bone rest positions (absolute, keyed-image pixels) and parent names.
BONES = [
    ("hip", None, (240, 430)),
    ("spine", "hip", (240, 300)),
    ("neck", "spine", (238, 140)),
    ("shoulder_l", "spine", (172, 186)),
    ("elbow_l", "shoulder_l", (150, 300)),
    ("wrist_l", "elbow_l", (140, 384)),
    ("shoulder_r", "spine", (300, 186)),
    ("elbow_r", "shoulder_r", (370, 240)),
    ("wrist_r", "elbow_r", (430, 246)),
    ("hip_l", "hip", (168, 440)),
    ("knee_l", "hip_l", (164, 540)),
    ("ankle_l", "knee_l", (166, 640)),
    ("hip_r", "hip", (240, 440)),
    ("knee_r", "hip_r", (240, 540)),
    ("ankle_r", "knee_r", (250, 630)),
]
BONE_POS = {name: np.array(p, float) for name, _, p in BONES}
BONE_PARENT = {name: parent for name, parent, _ in BONES}


def label_map(alpha_mask, shape):
    """Give each opaque pixel exactly one part label (index into REGIONS)."""
    h, w = shape
    labels = np.full((h, w), -1, np.int32)
    for index, (name, poly) in enumerate(REGIONS):
        m = Image.new("L", (w, h), 0)
        ImageDraw.Draw(m).polygon(poly, fill=255)
        hit = (np.asarray(m) > 0) & alpha_mask & (labels < 0)
        labels[hit] = index
    # Opaque pixels outside every region go to the nearest labelled pixel.
    missing = alpha_mask & (labels < 0)
    if missing.any():
        _, (iy, ix) = ndimage.distance_transform_edt(labels < 0, return_indices=True)
        nearest = labels[iy, ix]
        labels[missing] = nearest[missing]
    return labels


def refine_labels(arr, labels, alpha_mask):
    """Snap part borders to real image edges with a watershed.

    The hand-placed regions only seed the watershed. Each seed is shrunk so
    the border can move, and the flood follows the edges of the picture.
    """
    lum = arr[..., :3].astype(float).mean(axis=2)
    edges = sobel(ndimage.gaussian_filter(lum, 0.8))
    markers = np.zeros(labels.shape, np.int32)
    for index in range(len(REGIONS)):
        region = labels == index
        if not region.any():
            continue
        core = ndimage.binary_erosion(region, iterations=3)
        if not core.any():
            core = ndimage.binary_erosion(region, iterations=1)
        if not core.any():
            core = region
        markers[core & alpha_mask] = index + 1
    refined = watershed(edges, markers, mask=alpha_mask) - 1
    refined[~alpha_mask] = -1
    # Smooth the borders: blur each part's mask and let the strongest one win.
    count = len(REGIONS)
    probs = np.zeros((count,) + labels.shape, np.float32)
    for index in range(count):
        probs[index] = ndimage.gaussian_filter((refined == index).astype(np.float32), 2.5)
    smooth = probs.argmax(axis=0).astype(np.int32)
    smooth[~alpha_mask] = -1
    return smooth


def bone_segments(names):
    segments = []
    for name in names:
        parent = BONE_PARENT[name]
        start = BONE_POS[parent] if parent else BONE_POS[name]
        segments.append((name, start, BONE_POS[name]))
    return segments


def point_segment_distance(points, a, b):
    ab = b - a
    t = np.clip(((points - a) @ ab) / max(float(ab @ ab), 1e-6), 0.0, 1.0)
    proj = a + t[:, None] * ab
    return np.linalg.norm(points - proj, axis=1)


def build_skinned_mesh(name, part_mask, bbox, bone_names):
    x0, y0, x1, y1 = bbox
    ys, xs = np.nonzero(part_mask)
    inner = part_mask.copy()
    inner[ndimage.binary_erosion(part_mask, iterations=1)] = True  # keep the rim
    edge = part_mask & ~ndimage.binary_erosion(part_mask, iterations=2)
    grid = np.zeros_like(part_mask)
    grid[::7, ::7] = True
    sample = (grid & part_mask) | edge
    ys_s, xs_s = np.nonzero(sample)
    points = np.stack([xs_s, ys_s], axis=1).astype(float)
    # Corners of the mask bounding box keep the outline closed.
    corners = np.array([[xs.min(), ys.min()], [xs.max(), ys.min()], [xs.min(), ys.max()], [xs.max(), ys.max()]], float)
    points = np.vstack([points, corners])
    tri = Delaunay(points)
    keep = []
    for simplex in tri.simplices:
        c = points[simplex].mean(axis=0)
        cx, cy = int(round(c[0])), int(round(c[1]))
        if 0 <= cy < part_mask.shape[0] and 0 <= cx < part_mask.shape[1] and part_mask[cy, cx]:
            keep.append(simplex)
    triangles = np.array(keep, int)
    # Weights: inverse-distance to each allowed bone segment, keep the strongest two.
    segments = bone_segments(bone_names)
    dist = np.stack([point_segment_distance(points, a, b) for _, a, b in segments], axis=1)
    inv = 1.0 / np.maximum(dist, 1.0) ** 3
    top = np.argsort(-inv, axis=1)[:, :2]
    weights = np.zeros_like(inv)
    rows = np.arange(len(points))[:, None]
    weights[rows, top] = inv[rows, top]
    weights /= np.maximum(weights.sum(axis=1, keepdims=True), 1e-9)
    # Every vertex's influences must come only from bones that are in the list.
    uv = points - np.array([x0, y0], float)
    return {
        "name": name,
        "bbox": [int(x0), int(y0), int(x1), int(y1)],
        "vertices": [[round(float(x), 2), round(float(y), 2)] for x, y in points],
        "uvs": [[round(float(x), 2), round(float(y), 2)] for x, y in uv],
        "triangles": triangles.tolist(),
        "bones": bone_names,
        "weights": {bone_names[i]: [round(float(w), 5) for w in weights[:, i]] for i in range(len(bone_names))},
    }


def main():
    os.makedirs(PARTS_DIR, exist_ok=True)
    os.makedirs(RIG_DIR, exist_ok=True)
    src = Image.open(SRC).convert("RGBA")
    arr = np.asarray(src)
    h, w = arr.shape[:2]
    alpha_mask = arr[..., 3] > 16
    labels = label_map(alpha_mask, (h, w))
    labels = refine_labels(arr, labels, alpha_mask)

    review = np.zeros((h, w, 4), np.uint8)
    palette = [(255, 80, 80), (80, 200, 255), (255, 200, 60), (255, 140, 40), (120, 255, 120), (60, 220, 80), (200, 120, 255), (255, 255, 80), (80, 255, 220), (40, 160, 255), (255, 80, 200), (200, 60, 255), (160, 160, 160), (220, 220, 220), (255, 255, 255), (255, 160, 200)]
    for index, (name, _) in enumerate(REGIONS):
        mask = labels == index
        review[mask] = (*palette[index % len(palette)], 200)
    Image.fromarray(review, "RGBA").save(os.path.join(PARTS_DIR, "parts_labels_review.png"))

    parts = []
    skinned = []
    for index, (name, _) in enumerate(REGIONS):
        mask = labels == index
        if not mask.any():
            continue
        ys, xs = np.nonzero(mask)
        x0, y0, x1, y1 = int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1
        # Export the part's own pixels (no neighbour bleed), 1px pad.
        crop = arr[y0:y1, x0:x1].copy()
        bleed = ndimage.binary_dilation(mask, iterations=1) & alpha_mask
        crop_mask = bleed[y0:y1, x0:x1]
        crop[..., 3] = np.where(crop_mask, crop[..., 3], 0)
        Image.fromarray(crop, "RGBA").save(os.path.join(PARTS_DIR, f"{name}.png"))
        entry = {"name": name, "bbox": [x0, y0, x1, y1], "texture": f"res://Assets/Mutants/Djinn/Parts/{name}.png"}
        if name in SKINNED:
            skinned.append(build_skinned_mesh(name, mask, (x0, y0, x1, y1), SKINNED[name]))
        else:
            entry["bone"] = RIGID[name]
            parts.append(entry)

    rig = {
        "source_size": [w, h],
        "bones": [{"name": n, "parent": p, "position": list(map(float, pos))} for n, p, pos in BONES],
        "rigid_parts": parts,
        "skinned_parts": skinned,
    }
    with open(os.path.join(RIG_DIR, "djinn_rig.json"), "w") as f:
        json.dump(rig, f, separators=(",", ":"))
    print("parts", len(parts), "skinned", len(skinned))
    for s in skinned:
        print(s["name"], "verts", len(s["vertices"]), "tris", len(s["triangles"]))


if __name__ == "__main__":
    main()
