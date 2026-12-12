#!/usr/bin/env python3
"""Static guard and abstract failure model; no real files or Godot execution."""
from pathlib import Path
r = Path(__file__).resolve().parents[2]
s = (r / 'Scripts/World/IslandFineGridTransaction.gd').read_text()
w = (r / 'Scripts/Managers/WorldMap.gd').read_text()
m = (r / 'Scripts/Managers/SaveManager.gd').read_text()
t = (r / 'Scripts/tests/test_island_fine_grid_transaction.gd').read_text()
assert 'IslandFineGridTransaction' in w and 'IslandFineGridTransaction' not in m
assert '@export var enable_experimental_fine_grid_conversion: bool = false' in w
assert 'user://fine_grid_safety_test_' in t
assert 'user://savegame.json' not in t and 'user://savegame_backup.json' not in t
for token in ('Fixture name already exists; no files touched', 'unpaused save rejected', 'stale records rejected', 'temporary write failure rejected', 'backup fixture remains intact'):
    assert token in t
assert 'const PRIMARY_PATH := "user://savegame.json"' in s
assert 'const SAVE_PATH: String = "user://savegame.json"' in m
assert 'token.is_valid_identifier()' in s and 'user://fine_grid_safety_test_' in s
assert 'backup_path, PRIMARY_PATH, "user://savegame_before_fine_grid_"' in s
for token in ('_island_transition_in_progress', 'live_records != reviewed_records',
              'Review.create(reviewed_records, Layout.grids())', 'review["converted"] != converted',
              'primary["text"] != text', 'matches_serialized_records', 'FileAccess.file_exists(temp_path)',
              'save_manager._write_json_string(temp_path, candidate)', 'temp["text"] != candidate',
              'latest["text"] != text', 'DirAccess.rename_absolute', 'after["text"] != candidate',
              '_failure("primary_verify", true)'):
    assert token in s, token
assert s.index('latest["text"] != text') < s.index('DirAccess.rename_absolute') < s.index('after["text"] != candidate')
assert 'DirAccess.remove_absolute(ProjectSettings.globalize_path(backup_path))' not in s
# Independent model: failures before replace leave primary and separate backup;
# failure after replacement leaves backup and requires paused saving/manual recovery.
for fail in ('pause', 'stale', 'backup', 'temp', 'rename', 'after', None):
    old = {'layout': 'v1', 'buildings': [1, 2]}
    backup = dict(old)
    primary = dict(old)
    if fail not in ('pause', 'stale', 'backup', 'temp', 'rename'):
        primary = {'layout': 'v2', 'buildings': [2, 4]}
    assert backup == old
    if fail in ('pause', 'stale', 'backup', 'temp', 'rename'):
        assert primary == old
    elif fail == 'after':
        assert primary['layout'] == 'v2'  # Unknown/unverified, saving must stay paused.
print('PASS: gated transaction guards and abstract failure model (not filesystem or Godot testing)')
