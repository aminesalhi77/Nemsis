#!/usr/bin/env python3
"""Static guard coverage only, not a Godot or filesystem test."""
from pathlib import Path
r = Path(__file__).resolve().parents[2]
s = (r / 'Scripts/Managers/SaveManager.gd').read_text()
w = (r / 'Scripts/Managers/WorldMap.gd').read_text()
h = (r / 'Scripts/World/IslandBackupRecords.gd').read_text()
t = (r / 'Scripts/tests/test_island_backup_roundtrip.gd').read_text()
backup = s.split('func create_island_migration_backup(', 1)[1].split('\nfunc ', 1)[0]
for token in ('not save_game()', '_last_primary_write_ok', 'parsed.parse(text)', '"grounded"',
              'expected_layout not in ["grounded", "floating_islands_v1"]',
              'GameManager.world_layout != expected_layout', '!= expected_layout',
              'savegame_before_islands', 'savegame_before_fine_grid',
              'matches_serialized_records(saved.get("buildings_placed"), GameManager.saved_buildings_snapshot)',
              'FileAccess.file_exists(backup_path)', '_write_json_string(backup_path, text)', 'copy != text'):
    assert token in backup, token
assert 'not saved_records is Array' in h and 'JSON.stringify(current_records)' in h and 'saved_records == parser.data' in h
assert 'GameManager.saved_buildings_snapshot != records' in w
assert backup.index('GameManager.world_layout != expected_layout') < backup.index('not save_game()')
for stage in ('unsupported_backup_layout', 'primary_save', 'primary_read', 'primary_empty', 'primary_invalid_json',
              'unexpected_layout', 'building_snapshot_mismatch', 'backup_name_exists',
              'backup_write', 'backup_read', 'backup_mismatch'):
    assert f'_island_backup_failed("{stage}")' in backup
assert 'island_backup_failure_stage = ""' in backup
confirm = w.split('func _confirm_floating_island_migration()', 1)[1].split('\nfunc ', 1)[0]
assert confirm.index('if backup_path.is_empty():') < confirm.index('if GameManager.saved_buildings_snapshot != records:') < confirm.index('child.free()')
assert 'SaveManager.island_backup_failure_stage' in confirm
for token in ('changed position must fail', 'changed resource must fail', 'missing records must fail', 'wrong record type must fail'):
    assert token in t
print('PASS: serialized comparison, stale snapshot and byte verification guards present (static only)')
