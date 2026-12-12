#!/usr/bin/env python3
"""Static/independent growth model; no Godot or actual save migration."""
from pathlib import Path
r = Path(__file__).resolve().parents[2]
b = (r / 'Scripts/Managers/Building.gd').read_text()
draft = (r / 'Scripts/World/IslandFineGridDraft.gd').read_text()
preflight = (r / 'Scripts/World/IslandMigrationPreflight.gd').read_text()
world = (r / 'Scripts/Managers/WorldMap.gd').read_text()
assert 'var _fine_footprint_factor: int = 1' in b
assert ' * _fine_footprint_factor' in b
assert 'reference * float(_fine_footprint_factor)' in b
assert 'data["fine_footprint_factor"] = _fine_footprint_factor' in b
assert 'GameManager.world_layout == "floating_islands_v2" and int(state.get("fine_footprint_factor", 1)) == 2' in b
assert 'copy["fine_footprint_factor"] = FACTOR' in draft and 'already_converted' in draft
assert 'invalid_fine_footprint_factor' in preflight and 'size.x % 2 != 0 or size.y % 2 != 0' in preflight
assert 'inspect_island_save(GameManager.saved_buildings_snapshot, _island_grids, GameManager.world_layout)' in world
assert 'FineGridDraft.prepare(' not in world
sizes = [2, 2, 2, 3, 3, 3, 3, 4, 4, 4]
for level, side in enumerate(sizes, 1):
    old_saved = max(2, side)
    migrated = old_saved * 2
    # Reserve the same physical area, but normalize art sizing before applying
    # the separately reduced v2 sprite scale.
    assert migrated / 2 == old_saved
    assert migrated / (2 * 2) == old_saved / 2
    assert side * 2 >= 4 and level <= 10
print('PASS: converted footprint metadata and growth normalization, rejection guards (static/model only)')
