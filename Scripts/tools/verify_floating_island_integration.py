#!/usr/bin/env python3
"""Static/model checks only; never reads or writes user saves."""
from pathlib import Path
import re
r = Path(__file__).resolve().parents[2]
w = (r / 'Scripts/Managers/WorldMap.gd').read_text()
b = (r / 'Scripts/Managers/BuildingManager.gd').read_text()
s = (r / 'Scripts/Managers/SaveManager.gd').read_text()
g = (r / 'GameManager.gd').read_text()
p = (r / 'Scripts/World/IslandMigrationPreflight.gd').read_text()
t = (r / 'Scripts/tests/test_floating_island_migration.gd').read_text()
def fn(src, name):
    return src.split('func ' + name + '(', 1)[1].split('\nfunc ', 1)[0]
assert 'var world_layout: String = "floating_islands_v2"' in g
assert 'data.get("world_layout", "grounded")' in fn(g, 'apply_loaded_save_data')
assert '"world_layout": GameManager.world_layout' in fn(s, 'save_game')
assert fn(s, 'save_game').index('manager.is_moving') < fn(s, 'save_game').index('GameManager.sync_placed_buildings_snapshot()')
assert 'GameManager.world_layout in ["floating_islands_v1", "floating_islands_v2"]' in fn(w, '_ready')
assert 'PORTAL_SHADER' in fn(w, '_setup_floating_islands')
assert '_island_placement_adapter.art_to_global' in fn(w, 'world_to_map')
assert '_island_placement_adapter.global_to_art_center' in fn(w, 'map_to_world')
assert 'world_map.footprint_anchor' in fn(b, '_calculate_footprint_center')
assert 'current_ghost.visible = false' in fn(b, '_update_ghost_position')
assert '_island_placement_adapter' in fn(w, '_draw_placement_grid')
assert 'inspect_island_save' in fn(w, '_initialize_sanctuary_entities')
assert 'SaveManager._island_transition_in_progress = true' in fn(w, '_initialize_sanctuary_entities')
assert 'MigrationPreflight.inspect' in fn(w, '_offer_floating_island_migration')
confirm = fn(w, '_confirm_floating_island_migration')
for token in ('MigrationDraft.prepare_copy', 'create_island_migration_backup()', 'GameManager.world_layout = "floating_islands_v1"', 'bm.restore_saved_world(records, [])', 'main.call("go_to_base")'):
    assert token in confirm, token
assert confirm.index('MigrationDraft.prepare_copy') < confirm.index('create_island_migration_backup()') < confirm.index('child.free()') < confirm.index('GameManager.world_layout = "floating_islands_v1"')
backup = fn(s, 'create_island_migration_backup')
assert '_last_primary_write_ok' in backup and 'savegame_before_islands_' in backup and 'copy != text' in backup
assert 'overlapping_footprints' in p and 'missing_scene' in p
for token in ('converted save passes island preflight', 'overlapping save rejected', 'missing scene rejects migration'):
    assert token in t, token
# Independent capacity model for one of every building, with growing types at 4x4.
items = []
for scene in (r / 'Scenes/Buildings').glob('*.tscn'):
    match = re.search(r'^grid_size = Vector2i\((\d+), (\d+)\)', scene.read_text(), re.M)
    x, y = map(int, match.groups()) if match else (1, 1)
    if scene.stem in ('TownHall', 'GoldMine'):
        x = y = 4
    items.append((scene.stem, x, y))
occupied = [set(), set(), set()]
for name, width, height in sorted(items, key=lambda row: (-row[1] * row[2], row[0])):
    found = False
    for i, side in enumerate((8, 9, 7)):
        for y in range(side - height + 1):
            for x in range(side - width + 1):
                cells = {(x + dx, y + dy) for dx in range(width) for dy in range(height)}
                if cells.isdisjoint(occupied[i]):
                    occupied[i].update(cells)
                    found = True
                    break
            if found:
                break
        if found:
            break
    assert found, name
print('PASS: guarded integration, migration ordering and sample max-growth capacity (static/model only)')
