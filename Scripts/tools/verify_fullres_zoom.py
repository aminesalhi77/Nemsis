#!/usr/bin/env python3
"""Offline tiled reconstruction and viewport estimates; not runtime validation."""
from hashlib import sha256
import json
import math
import numpy as np
from PIL import Image
from prototype_fullres_zoom import SOURCE, OUTPUT, TILE, GUTTER, halve_in_strips, padded_tile, visible_tiles

meta = json.loads((OUTPUT / 'manifest.json').read_text())
assert meta['sha256'] == sha256(SOURCE.read_bytes()).hexdigest()
assert [(v['width'], v['height'], v['count']) for v in meta['levels']] == [(4096,4096,64), (2048,2048,16), (1024,1024,4), (512,512,1)]
image = np.asarray(Image.open(SOURCE).convert('RGBA'))
for level in range(4):
    h, w = image.shape[:2]
    count = 0
    for y in range(0, h, TILE):
        for x in range(0, w, TILE):
            actual = np.asarray(Image.open(OUTPUT / str(level) / f'{x//TILE}_{y//TILE}.png').convert('RGBA'))
            expected = padded_tile(image, x, y)
            assert np.array_equal(actual, expected), (level, x, y)
            assert np.array_equal(actual[GUTTER:GUTTER+TILE, GUTTER:GUTTER+TILE], image[y:y+TILE, x:x+TILE])
            count += 1
    assert count == meta['levels'][level]['count']
    if level < 3:
        image = halve_in_strips(image)
# Probe viewport model including off-center views; do not claim runtime VRAM.
maximum = 0
for width, height in ((1920,1080), (1080,1920), (2560,1080)):
    for zoom in (.5, .75, 1, 1.25, 1.5, 1.99, 2, 2.5, 3):
        for cx in range(0, 2049, 128):
            for cy in range(0, 2049, 128):
                level, cells = visible_tiles(zoom, cx, cy, width, height)
                side = 4096 // (2**level) // TILE
                assert all(0 <= x < side and 0 <= y < side for x,y in cells)
                maximum = max(maximum, len(cells))
assert maximum == 40  # sampled set; not a universal bound
print('PASS: 85 tile files match every core and gutter at 4 levels (offline only)')
print('Sampled viewport model maximum visible tiles:', maximum, '; uncompressed maximum MiB:', round(maximum * (TILE+2*GUTTER)**2*4/2**20, 2))
print('No overlap/prefetch, transition buffers, mipmaps, imported texture or GPU overhead included.')
