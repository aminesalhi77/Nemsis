#!/usr/bin/env python3
"""Structural safety checks; the manual Godot test is not run by this script."""
from pathlib import Path
r = Path(__file__).resolve().parents[2]
p = (r / 'Scripts/World/IslandSaveProposal.gd').read_text()
t = (r / 'Scripts/tests/test_island_save_proposal.gd').read_text()
world = (r / 'Scripts/Managers/WorldMap.gd').read_text()
manager = (r / 'Scripts/Managers/BuildingManager.gd').read_text()
save = (r / 'Scripts/Managers/SaveManager.gd').read_text()
for x in ('_whole_number', 'missing_or_invalid_footprint', 'missing_building_identity', 'no_space_found', 'Grids.can_place', '"proposals": []', '"record_index"'):
    assert x in p, x
assert all(x not in p for x in ('GameManager', 'SaveManager', 'FileAccess', 'save_game('))
assert all('IslandSaveProposal' not in source for source in (world, manager, save))
for x in ('proposal does not mutate save records', 'larger building assigned first', 'no partial migration on space failure', 'missing size fails closed'):
    assert x in t, x
print('PASS: dry-run proposal safeguards and no live save wiring (static only)')
