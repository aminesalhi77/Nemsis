#!/usr/bin/env python3
"""Static guard only; does not execute Godot or simulate filesystem writes."""
from pathlib import Path
root=Path(__file__).resolve().parents[2]
g=(root/'GameManager.gd').read_text()
body=g.split('func use_breed_dna_item(',1)[1].split('\nfunc ',1)[0]
for term in ('get_breeder_busy_uids()', 'BreedDnaItemTransaction.apply(', 'owned_mutants.duplicate(true)', 'inventory.duplicate(true)', 'if not SaveManager.save_game():', 'owned_mutants = previous_roster', 'inventory = previous_inventory', 'mutants_inventory_changed.emit()', 'inventory_changed.emit()', '_last_primary_write_ok'):
    assert term in body, term
assert body.index('BreedDnaItemTransaction.apply(') < body.index('owned_mutants = result.roster') < body.index('SaveManager.save_game()')
legacy=g.split('func use_inventory_item(',1)[1].split('\nfunc ',1)[0]
assert legacy.index('item_id.begins_with("breed_dna_")') < legacy.index('match item_id:')
print('PASS: dedicated DNA item path, breeder lock check and legacy fallback guard (static only).')
