#!/usr/bin/env python3
"""Numerical alpha invariants, not a guarantee of halo-free rendered edges."""
from hashlib import sha256
import numpy as np
from PIL import Image
from prepare_zoom_composite_alpha import COLOR, MASK, OUTPUT, fill_hidden_edge
with Image.open(COLOR) as im:
    rgb = np.asarray(im.convert('RGB'))
with Image.open(MASK) as im:
    alpha = np.asarray(im.convert('RGBA').getchannel('A').resize((4096, 4096), Image.Resampling.BILINEAR))
with Image.open(OUTPUT) as im:
    assert im.size == (4096, 4096) and im.mode == 'RGBA'
    result = np.asarray(im)
assert np.array_equal(alpha, result[:, :, 3])
for y in range(0, 4096, 256):
    sl = slice(y, y + 256)
    visible = alpha[sl] > 0
    assert np.array_equal(rgb[sl][visible], result[sl, :, :3][visible])
for x, y in ((0, 0), (4095, 0), (0, 4095), (4095, 4095), (1650, 1582), (3108, 1204)):
    assert result[y, x, 3] == 0
for x, y in ((600, 1200), (1900, 2040), (3200, 1600), (2020, 3100)):
    assert result[y, x, 3] == 255
# Hidden RGB can take an edge color but alpha and visible colors stay unchanged.
block = np.zeros((4, 4, 4), dtype=np.uint8)
block[1, 1] = (90, 70, 50, 255)
fill_hidden_edge(block)
assert tuple(block[1, 2]) == (90, 70, 50, 0) and tuple(block[1, 1]) == (90, 70, 50, 255)
print('PASS: exact resized reference alpha, preserved visible RGB, known gap samples and edge-color extension (offline only)')
print('Draft sha256:', sha256(OUTPUT.read_bytes()).hexdigest())
