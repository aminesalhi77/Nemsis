#!/usr/bin/env python3
"""Bake mutant sheet alpha + measure per-frame metrics.

Why this exists
---------------
The shipped art is opaque RGB on a flat magenta (#FF00FF) background, which used
to be removed live by `Scripts/Shaders/BlackKeyAlpha.gdshader`. Keying at import
time instead means:

  * no double implementation of "is this background?" (GDScript + shader),
  * no magenta fringing once textures are VRAM-compressed on Android,
  * correct mipmaps and correct sorting/blending.

The same pass measures what the animator needs and cannot guess:

  * the drawn contact frame of every attack sheet (widest silhouette),
  * per-frame silhouette centre X (so the idle loop does not jitter),
  * the silhouette top/bottom (so feet sit on the ground line and the HP bar is
    anchored to the real head height).

Output: `Data/mutant_sheet_metrics.json`, consumed by `CombatSpriteAnimator`.

It also bakes the world-map obstacle/prop art that is keyed at runtime by
`Scripts/Managers/Obstacle.gd`, so the shader can be dropped everywhere.

Usage
-----
    python3 Scripts/tools/bake_mutant_sheets.py            # bake + measure
    python3 Scripts/tools/bake_mutant_sheets.py --measure   # measure only
    python3 Scripts/tools/bake_mutant_sheets.py --check     # verify, no writes

Requires Pillow + numpy.
"""

from __future__ import annotations

import argparse
import json
import os
import sys
from typing import Dict, List, Tuple

try:
    import numpy as np
    from PIL import Image
except ImportError:  # pragma: no cover
    print("This tool needs Pillow and numpy: pip install pillow numpy", file=sys.stderr)
    raise SystemExit(2)

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SHEETS_DIR = os.path.join(REPO_ROOT, "Assets", "Mutants", "Sheets")
# Opaque magenta-backed world art that Obstacle.gd keys at runtime.
WORLD_DIRS = [
    os.path.join(REPO_ROOT, "Assets", "Environment"),
]
METRICS_PATH = os.path.join(REPO_ROOT, "Data", "mutant_sheet_metrics.json")

STATES = ("Idle", "Attack", "Hurt", "Die", "Flex")
GRID_COLS = 4
GRID_ROWS = 2

# Mirrors the shader: magenta dominance plus a distance falloff, with a despill
# pass so anti-aliased outline pixels do not leave a pink halo.
CHROMA_TOLERANCE = 0.42
CHROMA_SOFTNESS = 0.12


def _smoothstep(value: np.ndarray, edge0: float, edge1: float) -> np.ndarray:
    t = np.clip((value - edge0) / (edge1 - edge0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def key_alpha(rgb: np.ndarray) -> Tuple[np.ndarray, np.ndarray]:
    """Return (despilled rgb in 0..1, alpha mask in 0..1) for an RGB uint8 array."""
    arr = rgb.astype(np.float32) / 255.0
    r, g, b = arr[..., 0], arr[..., 1], arr[..., 2]

    distance = np.sqrt(((arr - np.array([1.0, 0.0, 1.0], dtype=np.float32)) ** 2).sum(-1))
    dominance = np.minimum(r, b) - g

    mask = _smoothstep(distance, CHROMA_TOLERANCE, CHROMA_TOLERANCE + CHROMA_SOFTNESS)
    strong = (dominance > 0.55) & (g < 0.28)
    dominance_mask = _smoothstep(0.72 - dominance, 0.0, 0.17)
    mask = np.where(strong, np.minimum(mask, dominance_mask), mask)
    mask = np.clip(mask, 0.0, 1.0)

    fringe = (mask < 0.98) & (dominance > 0.25)
    despill = np.where(fringe, (1.0 - mask) * 0.85, 0.0)
    out = arr.copy()
    for channel in (0, 2):
        out[..., channel] = out[..., channel] * (1.0 - despill) + g * despill
    return np.clip(out, 0.0, 1.0), mask


def alpha_to_foreground(alpha: np.ndarray, threshold: float = 0.5) -> np.ndarray:
    return alpha >= threshold


def measure_prefix(prefix: str) -> Dict:
    states: Dict[str, Dict] = {}
    impact = 4
    best_width = -1
    cell = [512, 512]

    for state in STATES:
        path = os.path.join(SHEETS_DIR, f"{prefix}_{state}.png")
        if not os.path.exists(path):
            continue
        image = Image.open(path).convert("RGBA")
        cell = [image.width // GRID_COLS, image.height // GRID_ROWS]
        arr = np.asarray(image)
        # Measure the *visible* silhouette: on keyed art the background may survive
        # beside a wide pose, so keyed pixels are treated as background even when
        # the alpha channel is still opaque.
        _, keyed_mask = key_alpha(arr[..., :3])
        fg = (arr[..., 3] >= 128) & (keyed_mask >= 0.5) if image.mode == "RGBA" else alpha_to_foreground(keyed_mask)

        cx_list: List[float] = []
        min_top = float(cell[1])
        max_bottom = 0.0
        widths: List[int] = []
        max_width = 0
        for index in range(GRID_COLS * GRID_ROWS):
            row, col = divmod(index, GRID_COLS)
            sub = fg[row * cell[1]:(row + 1) * cell[1], col * cell[0]:(col + 1) * cell[0]]
            ys, xs = np.nonzero(sub)
            if xs.size == 0:
                cx_list.append(cell[0] / 2.0)
                widths.append(0)
                continue
            cx_list.append(float(xs.min() + xs.max()) / 2.0)
            min_top = min(min_top, float(ys.min()))
            max_bottom = max(max_bottom, float(ys.max()))
            frame_width = int(xs.max() - xs.min() + 1)
            widths.append(frame_width)
            max_width = max(max_width, frame_width)

        states[state.lower()] = {
            "frames": GRID_COLS * GRID_ROWS,
            "cx": [round(v, 1) for v in cx_list],
            "top": round(min_top, 1),
            "bottom": round(max_bottom, 1),
            "width": max_width,
        }

        if state == "Attack":
            impact = int(np.argmax(widths))
            best_width = max(widths)

    return {"cell": cell, "impact": impact, "attack_widest": best_width, "states": states}


def discover_prefixes() -> List[str]:
    prefixes = set()
    for name in os.listdir(SHEETS_DIR):
        if not name.endswith(".png"):
            continue
        base = os.path.splitext(name)[0]
        for state in STATES:
            suffix = f"_{state}"
            if base.endswith(suffix):
                prefixes.add(base[: -len(suffix)])
                break
    return sorted(prefixes)


def _bake_file(path: str) -> bool:
    image = Image.open(path)
    is_rgba = image.mode == "RGBA"
    source = image.convert("RGB")
    rgb, mask = key_alpha(np.asarray(source))
    alpha = (mask * 255.0 + 0.5).astype(np.uint8)
    if is_rgba:
        # Already has alpha: only cut the residual magenta still sitting on
        # fully opaque pixels (edge fringe from a previous key).
        existing = np.asarray(image)[..., 3]
        combined = np.minimum(existing, alpha)
        if int(np.abs(combined.astype(int) - existing.astype(int)).max()) < 3:
            return False  # nothing left to key
        alpha = combined
    out = np.dstack([(rgb * 255.0).astype(np.uint8), alpha])
    out[alpha == 0] = [0, 0, 0, 0]  # keep mipmaps from bleeding key colour
    Image.fromarray(out, "RGBA").save(path, optimize=True)
    return True


def bake(prefixes: List[str]) -> int:
    baked = 0
    targets: List[str] = []
    for name in sorted(os.listdir(SHEETS_DIR)):
        if name.endswith(".png"):
            targets.append(os.path.join(SHEETS_DIR, name))
    for directory in WORLD_DIRS:
        for root, _dirs, files in os.walk(directory):
            for name in sorted(files):
                if name.endswith(".png"):
                    targets.append(os.path.join(root, name))

    for path in targets:
        if _bake_file(path):
            baked += 1
            print(f"  baked {os.path.relpath(path, REPO_ROOT)}")
    return baked


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--measure", action="store_true", help="skip the alpha bake")
    parser.add_argument("--check", action="store_true", help="report only, write nothing")
    args = parser.parse_args()

    if not os.path.isdir(SHEETS_DIR):
        print(f"missing {SHEETS_DIR}", file=sys.stderr)
        return 1

    prefixes = discover_prefixes()
    if not prefixes:
        print("no mutant sheets found", file=sys.stderr)
        return 1

    if not args.check and not args.measure:
        baked = bake(prefixes)
        print(f"baked alpha into {baked} sheet(s)")

    metrics = {}
    for prefix in prefixes:
        metrics[prefix] = measure_prefix(prefix)
        info = metrics[prefix]
        states = len(info["states"])
        print(f"  {prefix:24s} states={states} impact_frame={info['impact']}")

    if args.check:
        print(f"{len(metrics)} prefixes measured, nothing written")
        return 0

    with open(METRICS_PATH, "w", encoding="utf-8") as handle:
        json.dump(metrics, handle, indent=1, sort_keys=True)
        handle.write("\n")
    print(f"wrote {os.path.relpath(METRICS_PATH, REPO_ROOT)} ({len(metrics)} prefixes)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
