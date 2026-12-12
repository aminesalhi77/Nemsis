#!/usr/bin/env python3
"""Conservative fringe cleanup of the existing x2 map (offline; Pillow/NumPy/OpenCV)."""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
DIR = ROOT / 'Assets/Environment/FloatingIslands'
SOURCE = DIR / 'Islands_Upscaled_Candidate.png'
OUTPUT = DIR / 'Islands_Upscaled_Defringed.png'


def clean(image: np.ndarray) -> np.ndarray:
    out = image.copy()
    rgb = image[:, :, :3].astype(np.int16)
    alpha = image[:, :, 3]
    # Only near the silhouette AND partially transparent: grass interiors,
    # opaque outlines, bridges, and the whole alpha channel remain untouched.
    distance = cv2.distanceTransform((alpha > 0).astype(np.uint8), cv2.DIST_L2, 3)
    limit = np.maximum(rgb[:, :, 0], rgb[:, :, 2]) + 20
    fringe = (alpha > 0) & (alpha < 240) & (distance <= 3.0) & (rgb[:, :, 1] > 80) & (rgb[:, :, 1] > limit)
    out[:, :, 1][fringe] = np.minimum(rgb[:, :, 1][fringe], limit[fringe]).astype(np.uint8)
    return out


if __name__ == '__main__':
    image = np.asarray(Image.open(SOURCE).convert('RGBA'))
    result = clean(image)
    Image.fromarray(result, 'RGBA').save(OUTPUT, optimize=True)
    print('Changed edge colors:', int(np.any(result[:, :, :3] != image[:, :, :3], axis=2).sum()))
    print('Alpha preserved:', bool(np.array_equal(image[:, :, 3], result[:, :, 3])))
