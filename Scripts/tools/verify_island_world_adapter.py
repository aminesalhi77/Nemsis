#!/usr/bin/env python3
"""Static guard for island coordinate adapter; no engine testing."""
from pathlib import Path
r = Path(__file__).resolve().parents[2]
a = (r / 'Scripts/World/IslandWorldAdapter.gd').read_text()
p = (r / 'Scripts/World/FloatingIslandsPrototype.gd').read_text()
t = (r / 'Scripts/tests/test_island_world_adapter.gd').read_text()
w = (r / 'Scripts/Managers/WorldMap.gd').read_text()
for x in ('global_to_local', 'local_to_global', 'art_to_global', 'global_to_art_center', 'footprint_fits', 'region.intersects(other)', 'Grids.island_allows'):
    assert x in a, x
assert '_world_adapter.configure(trial_islands)' in p and '_world_adapter.art_to_global' in p and '_world_adapter.global_to_local' in p
assert 'GameManager.world_layout in ["floating_islands_v1", "floating_islands_v2"]' in w and 'IslandAdapter.new()' in w
for x in ('art point roundtrips at tile center', 'art gap is invalid', 'overlapping global regions rejected', 'masked global cell rejected'):
    assert x in t, x
assert all(x not in a for x in ('SaveManager', 'GameManager', 'FileAccess'))
print('PASS: disjoint global/local island adapter and gated world wiring (static only)')
