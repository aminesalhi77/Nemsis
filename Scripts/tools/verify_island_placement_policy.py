#!/usr/bin/env python3
"""Static checks; manual Godot tests exercise behavior when allowed."""
from pathlib import Path
root = Path(__file__).resolve().parents[2]
policy = (root / 'Scripts/World/IslandPlacementPolicy.gd').read_text()
test = (root / 'Scripts/tests/test_island_placement_policy.gd').read_text()
manager = (root / 'Scripts/Managers/BuildingManager.gd').read_text()
world = (root / 'Scripts/Managers/WorldMap.gd').read_text()
for fragment in ('regions_valid', '.encloses(footprint)', 'audit_saved_buildings', 'outside_single_island', 'overlapping_footprint', 'missing_or_invalid_footprint'):
    assert fragment in policy, fragment
assert 'save_game(' not in policy and 'GameManager' not in policy
assert 'IslandPlacementPolicy' not in manager and 'IslandPlacementPolicy' not in world
for fragment in ('4x4 fits island', 'bridge gap rejected', 'cannot span islands', 'audit never mutates'):
    assert fragment in test, fragment
print('PASS: standalone placement policy and non-mutating save audit are present (static only)')
