#!/usr/bin/env python3
"""Static save wiring and independent recovery model; not filesystem tests."""
from pathlib import Path
p = Path(__file__).resolve().parents[2]
s = (p/'Scripts/Managers/SaveManager.gd').read_text()
r = (p/'Scripts/World/SaveRecoveryRules.gd').read_text()
assert '"save_revision": next_revision' in s
assert s.index('_write_json_string(temp_path, content)') < s.index('DirAccess.rename_absolute(')
assert '_write_save_copy(first_path, serialized)' in s and '_write_save_copy(second_path, serialized)' in s
assert s.index('if not _write_save_copy(first_path, serialized):') < s.index('_write_save_copy(second_path, serialized)')
assert 'SaveRecoveryRules.choose(disk_primary, disk_backup)' in s and 'revision(newest) != _save_revision' in s
assert 'BACKUP_SAVE_PATH if retained == "primary" else SAVE_PATH' in s
assert '_save_revision = next_revision' in s and 'SaveRecoveryRules.choose(primary, backup)' in s
assert 'if _save_recovery_blocked:' in s and 'FileAccess.file_exists(SAVE_PATH + ".tmp")' in s
assert s.index('if _save_recovery_blocked:') < s.index('GameManager.sync_placed_buildings_snapshot()')
assert 'return "backup" if b > a else "primary"' in r
assert 'if a > 0 and a == b and primary != backup:' in r
assert 'not data.get("inventory") is Dictionary' in r and 'not data.get("owned_mutants") is Array' in r and 'not data.get("buildings_placed") is Array' in r
choose = lambda a,b: '' if a < 0 and b < 0 else ('backup' if b > a else 'primary')
assert choose(7,8) == 'backup' and choose(9,8) == 'primary' and choose(0,0) == 'primary' and choose(-1,-1) == ''
print('PASS: revision selection and staged-replace save wiring (static/model only).')
