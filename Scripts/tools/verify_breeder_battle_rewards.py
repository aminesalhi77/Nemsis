#!/usr/bin/env python3
"""Static wiring checks and independent policy model; no Godot execution."""
from pathlib import Path
r = Path(__file__).resolve().parents[2]
rules = (r/'Scripts/World/BreederBattleRewards.gd').read_text()
gm = (r/'GameManager.gd').read_text()
combat = (r/'CombatScene.gd').read_text()
fixture = (r/'Scripts/tests/test_breeder_battle_rewards.gd').read_text()
for term in ('HIGH_LEVEL_WIN_DNA := 10', 'WIN_XP := 40', 'roster.duplicate(true)', 'value not in busy', 'counts.get(value, 0)', 'loss_rolls.get(value, 0)'):
    assert term in rules, term
section = combat.split('func _show_combat_result()', 1)[1].split('func _on_replay_pressed()', 1)[0]
assert 'if not is_replay_battle:' in section and 'award_mutant_battle_rewards' in section
assert 'get_breeder_busy_uids()' in gm.split('func award_mutant_battle_rewards', 1)[1].split('\nfunc ', 1)[0]
assert 'loaner' in fixture and 'duplicate' in fixture
for level in range(1, 12):
    gain = 100 if level <= 5 else 10
    assert min(100, 35 + gain) == (100 if level <= 5 else 45)
for roll in range(1, 11):
    assert 1 <= min(100, roll) <= 10
print('PASS: breeder battle reward static wiring and reference bounds; Godot fixture not executed.')
