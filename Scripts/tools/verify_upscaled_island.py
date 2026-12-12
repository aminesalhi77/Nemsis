#!/usr/bin/env python3
"""Numerical safety checks, not proof of art quality or visual transparency."""
from hashlib import sha256
from pathlib import Path
import numpy as np
from PIL import Image
root = Path(__file__).resolve().parents[2]
model = root / 'Scripts/tools/models/FSRCNN/FSRCNN_x2.pb'
assert sha256(model.read_bytes()).hexdigest() == '366b33f0084c7b3f2bf6724f0a2c77bca94fcec9d7b6d72389d330073b380d5c'
source = Image.open(root / 'Assets/Environment/FloatingIslands/Islands_Uncropped_Candidate.png').convert('RGBA')
image = Image.open(root / 'Assets/Environment/FloatingIslands/Islands_Upscaled_Candidate.png').convert('RGBA')
assert image.size == (source.width * 2, source.height * 2)
a = np.asarray(image)
alpha = a[:, :, 3]
colors = a[:, :, :3].astype(np.int16)
excess = colors[:, :, 1] - np.maximum(colors[:, :, 0], colors[:, :, 2])
assert not np.any(np.concatenate((alpha[0], alpha[-1], alpha[:, 0], alpha[:, -1])))
assert not np.any((alpha > 0) & (colors[:, :, 1] > 150) & (excess > 60))
assert not np.any((alpha == 0) & (colors[:, :, 1] > 120) & (excess > 25))
for x, y in ((367, 160), (590, 440), (895, 330)):
    assert alpha[y * 2, x * 2] == 255
print('PASS: x2 dimensions, transparent border and sampled opacity/matte checks (numerical only)')
