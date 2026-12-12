#!/usr/bin/env python3
"""Offline alpha/bounds audit; not a rendered camera test."""
from hashlib import sha256
from pathlib import Path
import numpy as np
from PIL import Image

root = Path(__file__).resolve().parents[2]
path = root / 'Assets/Environment/Source/FloatingIslands/Zoom_Composite_2x_Defringed_Draft.png'
assert sha256(path.read_bytes()).hexdigest() == 'b6caba25e704a4efb3e48b3331dae545c34bba90d904eaf3e27b37d29955cc99'
alpha = np.asarray(Image.open(path).getchannel('A'))
inv = np.linalg.inv(np.array([[1.9357, .0009], [.0009, 2.0436]]))
offset = np.array([-180.5354, 124.3059])
total = outside = 0
for y in range(alpha.shape[0]):
    xs = np.flatnonzero(alpha[y] > 32)
    total += len(xs)
    old_x = inv[0, 0] * (xs * .5 - offset[0]) + inv[0, 1] * (y * .5 - offset[1])
    old_y = inv[1, 0] * (xs * .5 - offset[0]) + inv[1, 1] * (y * .5 - offset[1])
    outside += int(((old_x < 0) | (old_x > 1244) | (old_y < 0) | (old_y > 864)).sum())
edges = [int(np.count_nonzero(edge)) for edge in (alpha[0], alpha[-1], alpha[:, 0], alpha[:, -1])]
print(f'Alpha >32 mapped outside old art bounds: {outside} / {total} pixels')
print(f'Nonzero alpha on top/bottom/left/right texture edge: {edges}')
print('Not a Godot viewport, camera, import or visual test; low-alpha detail is excluded from the first count.')
