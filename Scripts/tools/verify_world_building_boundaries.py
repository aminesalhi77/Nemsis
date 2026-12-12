#!/usr/bin/env python3
"""Static checks; manual Godot scene-less test is not executed."""
from pathlib import Path
r = Path(__file__).resolve().parents[2]
w = (r / 'Scripts/Managers/WorldMap.gd').read_text()
b = (r / 'Scripts/Managers/BuildingManager.gd').read_text()
t = (r / 'Scripts/tests/test_world_building_boundaries.gd').read_text()
def fn(s, name):
    return s.split('func ' + name + '(', 1)[1].split('\nfunc ', 1)[0]
assert 'var _island_placement_adapter: Variant = null' in w
assert '_island_placement_adapter.footprint_fits(origin, size)' in fn(w, 'is_footprint_on_map')
assert 'map_radius' in fn(w, 'is_footprint_on_map')
for name in ('can_place_building', 'can_expand_building', 'register_obstacle'):
    assert 'is_footprint_on_map' in fn(b, name), name
assert 'occupant != building' in fn(b, 'can_expand_building')
assert 'GameManager.world_layout in ["floating_islands_v1", "floating_islands_v2"]' in w
assert '_island_placement_adapter.configure(_island_grids)' in w
for x in ('ground boundary rejects overflow', 'island outside old radius is buildable', 'gap is not buildable', 'expansion cannot cover another occupant'):
    assert x in t, x
print('PASS: shared gated ground/island building bounds and collision checks (static only)')
