#!/usr/bin/env python3
"""Compare resize artifacts at alpha edges, not a Godot or visual halo test."""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image
from prototype_zoom_tiles import reduce_alpha_correct
root = Path(__file__).resolve().parents[2]
path = root / 'Assets/Environment/Source/FloatingIslands/Zoom_Composite_2x_Alpha_Draft.png'
with Image.open(path) as im:
    rgba = np.asarray(im.convert('RGBA'))
    old = np.asarray(im.convert('RGBA').resize((2048, 2048), Image.Resampling.LANCZOS))
new = reduce_alpha_correct(rgba)
def saturated_edge_count(image):
    rgb = image[:, :, :3].astype(np.int16)
    alpha = image[:, :, 3]
    distance = cv2.distanceTransform((alpha > 0).astype(np.uint8), cv2.DIST_L2, 3)
    excess = rgb[:, :, 1] - np.maximum(rgb[:, :, 0], rgb[:, :, 2])
    return int(((alpha > 0) & (distance <= 3) & (rgb[:, :, 1] > 100) & (excess > 40)).sum())
old_count, new_count = saturated_edge_count(old), saturated_edge_count(new)
assert old_count == 28 and new_count == 0, (old_count, new_count)
print(f'PASS: measured {old_count} vs {new_count} highly green low-alpha edge pixels after premultiplied reduction (not visual proof)')
