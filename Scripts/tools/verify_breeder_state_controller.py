#!/usr/bin/env python3
"""Source checks for a still-isolated controller; no Godot/save execution."""
from pathlib import Path
import re
root=Path(__file__).resolve().parents[2]
s=(root/'Scripts/World/BreederBuilding.gd').read_text()
b=(root/'Scripts/World/BreederBalance.gd').read_text()
fx=(root/'Scripts/World/BreederAbsorptionFX.gd').read_text()
shop=(root/'Scripts/UI/ShopData.gd').read_text()
for token in ('func serialize_building()', 'state["breeding_state"]', 'func apply_saved_state', '_breeding_read_only = not _valid_state(breeding_state)', 'func is_breeding_active()', 'Transaction.start(', 'Transaction.cancel(', 'Transaction.complete(', 'if not SaveManager.save_game():', 'GameManager.owned_mutants = old_roster', 'GameManager.inventory = old_inventory', 'GameManager.sync_placed_buildings_snapshot()', 'set_parent_snapshots'):
    assert token in s, token
assert '"scene": "Breeder"' in shop
assert 'func preview_breeding_odds(' in s and 'func start_breeding(' in s and 'Outcome.select(' in s
assert 'Outcome.effective_weights(' in s and 'start_preselected(first_uid, second_uid, [], str(chosen.id))' in s
assert '_other_busy_uids()' in s and 'Outcome.candidates(' in s and 'incompatible_outcome' in s
assert 'is_breeding_active' in fx and 'now < int(breeding_state.started_at) + int(breeding_state.duration)' in s
assert 'const DURATIONS := [300, 900, 1800]' in b
for row in ('70, "Rare": 25, "Epic": 5, "Legendary": 0', '55, "Rare": 30, "Epic": 13, "Legendary": 2', '40, "Rare": 35, "Epic": 20, "Legendary": 5'):
    assert row in b
print('PASS: breeder state/save/controller wiring and provisional balance (static only).')
