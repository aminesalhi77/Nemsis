#!/usr/bin/env python3
"""Static/numerical draft checks, not a visual or segmentation-quality guarantee."""
from pathlib import Path
import hashlib
import numpy as np
from PIL import Image
from prepare_zoom_concept_candidate import create_draft, EXPECTED_SHA
root = Path(__file__).resolve().parents[2]
folder = root / 'Assets/Environment/Source/FloatingIslands'
source = folder / 'Zoom_Concept_Reference.png'
assert hashlib.sha256(source.read_bytes()).hexdigest() == EXPECTED_SHA
rgb = np.asarray(Image.open(source).convert('RGB'))
a = np.asarray(Image.open(folder / 'Zoom_Concept_Keyed_Draft.png').convert('RGBA'))
assert a.shape == (2048, 2048, 4)
assert np.array_equal(create_draft(rgb), a)
for x, y in ((0, 0), (2047, 0), (0, 2047), (2047, 2047), (825, 791), (1554, 602)):
    assert a[y, x, 3] == 0
for x, y in ((300, 600), (950, 1020), (1600, 800), (1010, 1550)):
    assert a[y, x, 3] == 255
opaque = a[:, :, 3] == 255
assert np.array_equal(a[:, :, :3][opaque], rgb[opaque])
assert np.all(a[a[:, :, 3] == 0, :3] == 0)
assert np.any((a[:, :, 3] > 0) & (a[:, :, 3] < 255))
world = (root / 'Scripts/Managers/WorldMap.gd').read_text()
assert 'Zoom_Concept_Keyed_Draft.png' not in world
print('PASS: reproducible source, transparent background samples and unaltered opaque pixels (numerical only)')
