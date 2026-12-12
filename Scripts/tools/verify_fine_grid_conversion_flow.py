#!/usr/bin/env python3
"""Static ordering and failure guards; not Godot or actual save testing."""
from pathlib import Path
r = Path(__file__).resolve().parents[2]
w = (r / 'Scripts/Managers/WorldMap.gd').read_text()
g = (r / 'GameManager.gd').read_text()
s = (r / 'Scripts/Managers/SaveManager.gd').read_text()
def fn(text, name):
    return text.split('func ' + name + '(', 1)[1].split('\nfunc ', 1)[0]
offer = fn(w, '_offer_fine_grid_conversion')
confirm = fn(w, '_confirm_fine_grid_conversion')
restore = fn(w, '_initialize_sanctuary_entities')
assert '@export var enable_experimental_fine_grid_conversion: bool = false' in w
assert 'enable_experimental_fine_grid_conversion' in restore and 'GameManager.world_layout == "floating_islands_v1"' in restore
assert 'if not enable_experimental_fine_grid_conversion' in offer
assert '_fine_grid_dialog.confirmed.connect(_confirm_fine_grid_conversion)' in offer
assert 'FineGridTransaction.commit' not in offer and 'save_game(' not in offer
for item in ('FineGridReview.confirm_copy', 'create_island_migration_backup("floating_islands_v1")',
             'GameManager.saved_buildings_snapshot != records', 'SaveManager._island_transition_in_progress = true',
             'FineGridTransaction.commit', 'if not result.get("ok", false):', 'SaveManager._fine_grid_reload_pending = true',
             'child.free()', 'GameManager.world_layout = "floating_islands_v2"', 'main.call("go_to_base")'):
    assert item in confirm, item
ordered = ('FineGridReview.confirm_copy', 'create_island_migration_backup("floating_islands_v1")',
           'GameManager.saved_buildings_snapshot != records', 'SaveManager._island_transition_in_progress = true',
           'FineGridTransaction.commit', 'if not result.get("ok", false):', 'child.free()',
           'GameManager.world_layout = "floating_islands_v2"', 'main.call("go_to_base")')
positions = [confirm.index(x) for x in ordered]
assert positions == sorted(positions)
failed_branch = confirm.split('if not result.get("ok", false):', 1)[1].split('SaveManager._fine_grid_reload_pending = true', 1)[0]
assert 'return' in failed_branch and '_island_transition_in_progress = false' not in failed_branch
assert restore.index('_fine_grid_restore_matches') < restore.index('_fine_grid_reload_pending = false') < restore.index('_island_transition_in_progress = false')
assert 'var fine_grid_offer_shown: bool = false' in g and 'var _fine_grid_reload_pending: bool = false' in s
assert 'fine_grid_offer_shown' not in fn(s, 'save_game')
print('PASS: experimental off-by-default offer, approval/backup/commit ordering and restore guard (static only)')
