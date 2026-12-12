#!/usr/bin/env python3
"""Numerical guard only: no claim about appearance, importing or rendering."""
from pathlib import Path
import sys
import numpy as np
from PIL import Image
root = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(root / 'Scripts/tools'))
from clean_island_fringe import clean
folder = root / 'Assets/Environment/FloatingIslands'
source = np.asarray(Image.open(folder / 'Islands_Upscaled_Candidate.png').convert('RGBA'))
result = np.asarray(Image.open(folder / 'Islands_Upscaled_Defringed.png').convert('RGBA'))
assert source.shape == result.shape == (1728, 2488, 4)
assert np.array_equal(source[:, :, 3], result[:, :, 3])
assert np.array_equal(source[:, :, 0], result[:, :, 0])
assert np.array_equal(source[:, :, 2], result[:, :, 2])
assert np.array_equal(source[source[:, :, 3] >= 240], result[source[:, :, 3] >= 240])
assert np.array_equal(clean(source), result), 'output differs from reproducible cleanup'
changed = int(np.any(source[:, :, :3] != result[:, :, :3], axis=2).sum())
assert changed > 0
world = (root / 'Scripts/Managers/WorldMap.gd').read_text()
assert 'Islands_Upscaled_Defringed.png' in world
assert 'ISLAND_ART_SIZE := Vector2(1244.0, 864.0)' in world
assert 'ISLAND_SCALE * 0.5' in world
print(f'PASS: {changed} partial-alpha edge colors adjusted; alpha and all opaque pixels unchanged (numerical only)')
