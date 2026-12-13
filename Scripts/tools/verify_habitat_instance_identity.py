#!/usr/bin/env python3
"""Offline static and identity-model checks, not execution of GDScript."""
from pathlib import Path
import secrets
root = Path(__file__).resolve().parents[2]
script = (root / 'Scripts/World/MutantHabitatBuilding.gd').read_text()
assignments = (root / 'Scripts/World/MutantHabitatAssignments.gd').read_text()
fixture = (root / 'Scripts/tests/test_mutant_habitat_assignments.gd').read_text()
assert 'Crypto.new().generate_random_bytes(16)' in script
assert 'state["habitat_id"] = _saved_habitat_id if _metadata_read_only else _habitat_id' in script
assert 'if value == building_name:' in script and '_habitat_id = _saved_habitat_id' in script
assert 'not _valid_saved_habitat_id(_saved_habitat_id)' in script
assert 'GameManager.owned_mutants, _habitat_id, uid)' in script
assert 'GameManager.owned_mutants, _habitat_id, corner)' in script
assert 'record.get("habitat_id") == _habitat_id' in script
assert 'func has_usable_habitat_identity()' in script
assert 'other_state.get("habitat_id") == _habitat_id' in script
manager = (root / 'Scripts/Managers/BuildingManager.gd').read_text()
assert manager.index('if not bool(ghost.call("has_usable_habitat_identity")):') < manager.index('GameManager.consume_stored_building(item_id)')
assert 'ids.has(id_value)' in assignments and 'occupied.has(uid)' in assignments
assert 'var same_gene: Array' in fixture and 'duplicate_id' in fixture
# Model the accepted serialized format; this checks assumptions, not Godot.
def valid(value, building):
    return isinstance(value, str) and (value == building or
        (len(value) == 36 and value.startswith('hab_') and all(c in '0123456789abcdef' for c in value[4:])))
ids = {'hab_' + secrets.token_hex(16) for _ in range(1000)}
assert len(ids) == 1000 and all(valid(i, 'PyroHabitat') for i in ids)
assert valid('PyroHabitat', 'PyroHabitat')
assert not valid('TerraHabitat', 'PyroHabitat')
for bad in ('', 'hab_', 'hab_' + 'z' * 32, 'hab_' + 'a' * 31, None):
    assert not valid(bad, 'PyroHabitat')
print('PASS: instance identity wiring and format model; Godot fixture and save/reload not run.')
