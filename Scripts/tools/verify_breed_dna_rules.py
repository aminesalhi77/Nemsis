#!/usr/bin/env python3
"""Offline reference-model and source-wiring checks; not GDScript execution."""
from pathlib import Path
from math import ceil, isfinite
root = Path(__file__).resolve().parents[2]
s = (root / 'Scripts/World/BreedDnaRules.gd').read_text()
fixture = (root / 'Scripts/tests/test_breed_dna_rules.gd').read_text()
assert 'const ITEM_GAINS := [1, 10, 50, 100]' in s
assert 'if mutant_level <= 5:' in s and 'return FULL' in s
assert 'loss_roll < 1 or loss_roll > 10' in s
assert 'return mini(FULL, current + gain)' in s
assert 'first_uid != second_uid' in s and 'not first_busy and not second_busy' in s
assert 'elapsed_seconds >= duration_seconds' in s and 'ceili(FULL * elapsed_seconds / duration_seconds)' in s
assert 'GameManager' not in s and 'SaveManager' not in s
assert 'Rules.cancel_remaining(50.0, 100.0) == 50' in fixture

def remaining(elapsed, duration):
    if not isfinite(elapsed) or not isfinite(duration) or elapsed < 0 or duration <= 0 or elapsed >= duration:
        return -1
    return 100 - min(100, max(0, ceil(100 * elapsed / duration)))
for elapsed, result in [(0, 100), (.1, 99), (25, 75), (50, 50), (99, 1), (100, -1), (-1, -1)]:
    assert remaining(elapsed, 100) == result
assert remaining(float('nan'), 100) == -1 and remaining(0, 0) == -1
for current in range(101):
    for item in (1, 10, 50, 100):
        assert 0 <= min(100, current + item) <= 100
print('PASS: Breed DNA source wiring and offline reference model; GDScript fixture not run.')
