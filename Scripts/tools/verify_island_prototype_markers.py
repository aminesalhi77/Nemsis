#!/usr/bin/env python3
"""Static-only guards for isolated prototype marker behavior."""
from pathlib import Path
r = Path(__file__).resolve().parents[2]
p = (r / 'Scripts/World/FloatingIslandsPrototype.gd').read_text()
g = (r / 'Scripts/World/IslandGridGuide.gd').read_text()
t = (r / 'Scripts/tests/test_island_prototype_markers.gd').read_text()
w = (r / 'Scripts/Managers/WorldMap.gd').read_text()
for x in ('InputEventScreenTouch', 'InputEventMouseButton', '_world_adapter.art_to_global', '_grid_runtime.set_footprint', '_clear_markers', 'range(1, 5)', 'affine_inverse()'):
    assert x in p, x
for x in ('preview_valid', 'draw_colored_polygon', 'occupied_by_island'):
    assert x in g, x
for x in ('4x4 trial marker occupies 16 cells', 'same local tiles are independent', 'marker cannot extend beyond island'):
    assert x in t, x
assert all(x not in p for x in ('GameManager', 'SaveManager', 'BuildingManager'))
assert 'FloatingIslandsPrototype' not in w
print('PASS: isolated trial markers, grid checks, mouse/touch wiring and no save access (static only)')
