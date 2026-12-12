#!/usr/bin/env python3
"""Static guard coverage only, not a Godot or filesystem test."""
from pathlib import Path
r = Path(__file__).resolve().parents[2]
s = (r / 'Scripts/Managers/SaveManager.gd').read_text()
w = (r / 'Scripts/Managers/WorldMap.gd').read_text()
h = (r / 'Scripts/World/IslandBackupRecords.gd').read_text()
t = (r / 'Scripts/tests/test_island_backup_roundtrip.gd').read_text()
backup = s.split('func create_island_migration_backup()', 1)[1].split('\nfunc ', 1)[0]
for token in ('not save_game()', '_last_primary_write_ok', 'parsed.parse(text)', '"grounded"',
              'matches_serialized_records(saved.get("buildings_placed"), GameManager.saved_buildings_snapshot)',
              'FileAccess.file_exists(backup_path)', '_write_json_string(backup_path, text)', 'copy != text'):
    assert token in backup, token
assert 'not saved_records is Array' in h and 'JSON.stringify(current_records)' in h and 'saved_records == parser.data' in h
assert 'GameManager.saved_buildings_snapshot != records' in w
for token in ('changed position must fail', 'changed resource must fail', 'missing records must fail', 'wrong record type must fail'):
    assert token in t
print('PASS: serialized comparison, stale snapshot and byte verification guards present (static only)')
