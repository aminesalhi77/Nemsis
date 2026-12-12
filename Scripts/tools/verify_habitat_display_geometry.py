#!/usr/bin/env python3
"""Numerical size-budget check, not Godot rendering or clipping validation."""
from pathlib import Path
import json
import math

root = Path(__file__).resolve().parents[2]
rigs = sorted((root / 'Assets/Mutants').glob('*/*_Rig.json'))
assert len(rigs) >= 16
count = 0
for path in rigs:
    data = json.loads(path.read_text())
    if path.parent.name == 'Unrigged':
        continue
    master_w, master_h = data['master_size']
    assert master_w > 0 and master_h > 0
    for tile_w, tile_h in ((32, 16), (64, 32)):
        for side in (3, 4, 5):
            width, height = tile_w * side, tile_h * side
            scale = max(0.001, min(height * .55 / master_h, width * .28 / master_w))
            assert math.isfinite(scale)
            assert master_h * scale <= height * .55 + .01
            assert master_w * scale <= width * .28 + .01
            # Position of the highest point using the full master rectangle:
            rear_head = -height * .82 - master_h * scale
            logo_center = -height * .67 - max(12, min(240, height * .85))
            logo_radius = max(8, min(160, height * .26)) * .5
            assert logo_center + logo_radius <= rear_head + .01, (path, side, tile_w)
            count += 1
source = (root / 'Scripts/World/MutantHabitatBuilding.gd').read_text()
for term in ('height * 0.85', 'height * 0.55', 'width * 0.28', '-height * 0.82'):
    assert term in source
print(f'PASS {count} rig/level/layout size budgets and rear-corner logo clearance (geometry model only).')
print('Art, animation extents, overlap, legibility and Godot rendering remain untested.')
