#!/usr/bin/env python3
"""Static contract and independent model checks; does not execute GDScript."""
from pathlib import Path
from copy import deepcopy
root = Path(__file__).resolve().parents[2]
s = (root / 'Scripts/World/BreederTransaction.gd').read_text()
f = (root / 'Scripts/tests/test_breeder_transaction.gd').read_text()
for token in ('roster.duplicate(true)', 'inventory.duplicate(true)', 'parent_uids', 'started_at', 'duration', 'outcome_id', 'first_uid in busy_uids', 'parents_missing_or_ambiguous', 'parent_dna_changed', '"larva:" + state.outcome_id', 'unknown_outcome'):
    assert token in s, token
assert 'GameManager' not in s and 'SaveManager' not in s
assert 'Tx.complete(done.station' in f and 'roster == before' in f
# Simple model of completed-state application, not a test of GDScript itself.
roster = [{'uid': 'a', 'breed_dna': 100}, {'uid': 'b', 'breed_dna': 100}]
inv = {'larva:child': 2}
updated, inventory = deepcopy(roster), deepcopy(inv)
for parent in updated: parent['breed_dna'] = 0
inventory['larva:child'] += 1
assert roster[0]['breed_dna'] == 100 and inv['larva:child'] == 2
assert updated[0]['breed_dna'] == updated[1]['breed_dna'] == 0 and inventory['larva:child'] == 3
print('PASS: transaction contract wiring and independent copy model; GDScript and save behavior untested.')
