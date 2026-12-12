#!/usr/bin/env python3
"""Static checks and independent arithmetic examples, not a Godot runtime test."""
from pathlib import Path
from math import floor
root = Path(__file__).resolve().parents[2]
source = (root / 'Scripts/World/SeparateIslandGrids.gd').read_text()
test = (root / 'Scripts/tests/test_separate_island_grids.gd').read_text()
world = (root / 'Scripts/Managers/WorldMap.gd').read_text()
manager = (root / 'Scripts/Managers/BuildingManager.gd').read_text()
for expected in ('footprint_fits', 'island_allows', 'allowed_cells', 'axis_x.cross(axis_y)', 'occupied_by_island.get(island_id, {})', 'result = {"island_id"', 'if not result.is_empty():'):
    assert expected in source, expected
for expected in ('gap is not a tile', 'same local cell on second island is free', '4x4 footprint fits', 'ambiguous projection is rejected', 'footprint cannot cover a masked tile', 'out of bounds mask fails closed'):
    assert expected in test, expected
assert 'SeparateIslandGrids' not in world and 'SeparateIslandGrids' not in manager
# Independent projection math sanity check on the documented fixture.
ox, oy = 600, 100
ax, ay, bx, by = 32, 16, -32, 16
x, y = ox + 2.5 * ax + 3.5 * bx, oy + 2.5 * ay + 3.5 * by
det = ax * by - ay * bx
gx = ((x - ox) * by - (y - oy) * bx) / det
gy = (ax * (y - oy) - ay * (x - ox)) / det
assert (floor(gx), floor(gy)) == (2, 3)
print('PASS: separate grid IDs, footprint bounds, namespaced occupancy and projection fixture (static/model only)')
