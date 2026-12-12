#!/usr/bin/env python3
"""Numerical reconstruction/gutter checks; not a Godot rendering or VRAM test."""
from hashlib import sha256
import json
import numpy as np
from PIL import Image
from prototype_zoom_tiles import SOURCE, OUTPUT, TILE, GUTTER, make_levels, reduce_alpha_correct

source = np.asarray(Image.open(SOURCE).convert('RGBA'))
meta = json.loads((OUTPUT / 'manifest.json').read_text())
assert meta['source_sha256'] == sha256(SOURCE.read_bytes()).hexdigest()
assert (meta['tile_core'], meta['gutter']) == (TILE, GUTTER)
levels = make_levels(source)
assert [(x.shape[1], x.shape[0]) for x in levels] == [(2048, 2048), (1024, 1024), (512, 512)]
assert [len(item['tiles']) for item in meta['levels']] == [16, 4, 1]
for i, (expected, entry) in enumerate(zip(levels, meta['levels'])):
    h, w = expected.shape[:2]
    reconstruction = np.zeros_like(expected)
    coverage = np.zeros((h, w), dtype=np.uint8)
    padded = np.pad(expected, ((GUTTER, GUTTER), (GUTTER, GUTTER), (0, 0)), mode='edge')
    for item in entry['tiles']:
        x, y, cw, ch = (item[k] for k in ('x', 'y', 'width', 'height'))
        tile = np.asarray(Image.open(OUTPUT / f'level_{i}' / item['file']).convert('RGBA'))
        assert tile.shape == (ch + 2*GUTTER, cw + 2*GUTTER, 4)
        assert np.array_equal(tile, padded[y:y+ch+2*GUTTER, x:x+cw+2*GUTTER])
        reconstruction[y:y+ch, x:x+cw] = tile[GUTTER:GUTTER+ch, GUTTER:GUTTER+cw]
        coverage[y:y+ch, x:x+cw] += 1
    assert np.all(coverage == 1) and np.array_equal(reconstruction, expected)
# Prove transparent hidden RGB does not taint a downsampled opaque red pixel.
sample = np.array([[[255, 0, 0, 255], [0, 255, 0, 0]], [[0, 255, 0, 0], [0, 255, 0, 0]]], dtype=np.uint8)
out = reduce_alpha_correct(sample)[0, 0]
assert tuple(out[:3]) == (255, 0, 0) and out[3] == 64
print('PASS: pixel-exact L0 reconstruction, 21 tile cores, gutters and alpha-aware reductions (offline only)')
