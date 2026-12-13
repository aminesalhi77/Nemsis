#!/usr/bin/env python3
"""Static menu contract and independent filter model; no Godot UI execution."""
from pathlib import Path
root = Path(__file__).resolve().parents[2]
menu = (root / 'Scripts/UI/BreederSelectionMenu.gd').read_text()
rules = (root / 'Scripts/UI/BreederRosterRules.gd').read_text()
scene = (root / 'Scenes/UI/BreederSelectionMenu.tscn').read_text()
fixture = (root / 'Scripts/tests/test_breeder_roster_rules.gd').read_text()
for term in ('LineEdit.new()', 'OptionButton.new()', 'CheckBox.new()', 'ScrollContainer.new()', 'Only ready (100% DNA)', 'parents_changed.emit', 'uid == _uids[1 - _active_slot]', '_action.disabled = true', 'roster.duplicate(true)'):
    assert term in menu, term
for term in ('func uid_counts', 'func eligible', 'func matches', 'uid not in busy', '== 100', 'dna(mutant)'):
    assert term in rules, term
assert 'BreederSelectionMenu.gd' in scene and 'Rules.uid_counts([pyro, pyro.duplicate(true)])' in fixture
assert 'GameManager' not in menu and 'SaveManager' not in menu
# A separate, deliberately small reference model rather than engine execution.
roster = [{'uid': 'a', 'name': 'Flame', 'genes': ['Pyro', 'Mecha'], 'rarity': 'Rare', 'breed_dna': 100}, {'uid': 'b', 'name': 'Wave', 'genes': ['Aqua'], 'rarity': 'Common', 'breed_dna': 25}]
def eligible(m, busy): return m['breed_dna'] == 100 and m['uid'] not in busy and sum(x['uid'] == m['uid'] for x in roster) == 1
assert eligible(roster[0], []) and not eligible(roster[0], ['a']) and not eligible(roster[1], [])
assert 'flam' in roster[0]['name'].lower() and 'Mecha' in roster[0]['genes']
print('PASS: isolated breeder menu contract and independent filter model; Godot UI not executed.')
