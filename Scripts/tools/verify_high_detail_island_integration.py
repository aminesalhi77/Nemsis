#!/usr/bin/env python3
"""Static and numerical transform checks; not Godot or placement validation."""
from hashlib import sha256
from pathlib import Path
import json
import re
import numpy as np
from PIL import Image
from build_zoom_alignment_review import LAYOUT, OUTPUT, PATTERN

root = Path(__file__).resolve().parents[2]
world = (root / 'Scripts/Managers/WorldMap.gd').read_text()
review = json.loads(OUTPUT.read_text())
art = root / 'Assets/Environment/Source/FloatingIslands/Zoom_Composite_2x_Defringed_Draft.png'
assert sha256(art.read_bytes()).hexdigest() == 'b6caba25e704a4efb3e48b3331dae545c34bba90d904eaf3e27b37d29955cc99'
with Image.open(art) as im:
    assert im.size == (4096, 4096) and im.mode == 'RGBA'
assert '@export var use_high_detail_islands: bool = true' in world
assert 'DETAILED_ISLAND_ART if use_high_detail_islands else ISLAND_ART' in world
assert 'old_to_world * old_to_concept.affine_inverse() * pixels_to_concept' in world
assert 'portal.position = (Vector2(949, 111) - ISLAND_ART_SIZE * 0.5) * ISLAND_SCALE' in world
assert review['layout_sha256'] == sha256(LAYOUT.read_bytes()).hexdigest()
m = np.array(review['matrix'], dtype=float)
assert 'Vector2(1.9357, 0.0009), Vector2(0.0009, 2.0436), Vector2(-180.5354, 124.3059)' in world
assert abs(np.linalg.det(m[:, :2])) > 1.0
for row in re.findall(PATTERN, LAYOUT.read_text()):
    ox, oy, ax, ay, bx, by = map(float, row[3:9])
    for x in range(int(row[-2]) + 1):
        for y in range(int(row[-1]) + 1):
            old = np.array([ox + x * ax + y * bx, oy + x * ay + y * by])
            concept = m[:, :2] @ old + m[:, 2]
            recovered = np.linalg.solve(m[:, :2], concept - m[:, 2])
            assert np.allclose(old, recovered, atol=1e-9)
print('PASS: candidate wiring, fallback and affine/grid roundtrip (static/model only)')
