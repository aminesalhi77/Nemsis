#!/usr/bin/env python3
"""Non-live transparency draft from selected concept; inspect manually in Godot.

Requires NumPy, Pillow and opencv-python. The fixed background seeds and
thresholds apply only to this 2048x2048 reference; they are not general matting.
"""
from pathlib import Path
import hashlib
import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / 'Assets/Environment/Source/FloatingIslands/Zoom_Concept_Reference.png'
OUT = ROOT / 'Assets/Environment/Source/FloatingIslands/Zoom_Concept_Keyed_Draft.png'
EXPECTED_SHA = 'cefb9748b51d94a1cadfd5aa25965b06fd59e39c8f7ebad44d2b8b338488c376'


def create_draft(rgb: np.ndarray) -> np.ndarray:
    assert rgb.shape == (2048, 2048, 3)
    # Background is a near-neutral charcoal, not a flat single color.
    delta = np.max(np.abs(rgb.astype(np.int16) - np.array([47, 48, 53], dtype=np.int16)), axis=2)
    charcoal = (delta <= 5).astype(np.uint8)
    _, labels = cv2.connectedComponents(charcoal, connectivity=8)
    # Four corners plus two isolated openings identified in this image. Only
    # connected background is removed: similarly colored stone elsewhere is
    # not wholesale keyed. Verify seeds remain inside detected background.
    seeds = ((0, 0), (2047, 0), (0, 2047), (2047, 2047), (825, 791), (1554, 602))
    ids = {int(labels[y, x]) for x, y in seeds}
    assert 0 not in ids and len(ids) == 3
    bg = np.isin(labels, tuple(ids))
    foreground = (~bg).astype(np.uint8)
    distance = cv2.distanceTransform(foreground, cv2.DIST_L2, 3)
    alpha = np.clip((distance - 0.45) / 1.5, 0, 1)
    rgba = np.dstack((rgb, np.round(alpha * 255).astype(np.uint8)))
    # Clear hidden RGB to avoid carrying the charcoal backdrop into filtering.
    rgba[alpha == 0, :3] = 0
    return rgba


def main() -> None:
    assert hashlib.sha256(SOURCE.read_bytes()).hexdigest() == EXPECTED_SHA
    rgba = create_draft(np.asarray(Image.open(SOURCE).convert('RGB')))
    Image.fromarray(rgba, 'RGBA').save(OUT, optimize=True)
    print('Saved non-live candidate; alpha-zero:', int((rgba[:, :, 3] == 0).sum()))


if __name__ == '__main__':
    main()
