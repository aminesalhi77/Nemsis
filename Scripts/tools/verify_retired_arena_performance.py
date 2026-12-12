#!/usr/bin/env python3
"""Static regression checks; runtime, FPS and saves still need PC testing."""
import json
from pathlib import Path
root = Path(__file__).resolve().parents[2]
ids = {'mutant_085','mutant_086','mutant_006','mutant_012','mutant_061','mutant_093','mutant_057','mutant_044','mutant_010'}
for path in ('Data/mutants.json', 'Data/game_data.json'):
    data = json.loads((root / path).read_text())['mutants']
    assert not ids.intersection(m['id'] for m in data), path
    assert len(data) == 16
squad = (root / 'Scripts/Mutants/ArenaSquad.gd').read_text()
for id in ids: assert '"' + id + '"' in squad
assert 'not is_retired(mutant)' in squad and 'is_retired(mutant) or' in squad
assert 'mini(CAPACITY, query(owned).size())' in squad
save = (root / 'GameManager.gd').read_text()
assert 'if ArenaSquad.is_retired(m_dict):' in save
assert 'owned_mutants.append(m_dict)' in save.split('if ArenaSquad.is_retired(m_dict):', 1)[1].split('elif mutant_catalog.has(tid):', 1)[0]
assert 'legacy_save_value' in save
ui = (root / 'Scenes/UI/SquadSelectUI.gd').read_text()
assert 'LOANERS FILL EMPTY' in ui and 'ArenaSquad.query(owned).size()' in ui
scene = (root / 'CombatScene.gd').read_text()
assert '_initial_player_dicts = _without_retired(_initial_player_dicts)' in scene
assert '_initial_enemy_dicts = _without_retired(_initial_enemy_dicts)' in scene
assert '_pick_league_scaled_enemies(3 - _initial_player_dicts.size(), rng, false)' in scene
assert 'if allow_boss and rng.randf() < 0.10:' in scene
visual = (root / 'Scripts/Managers/CombatVisualController.gd').read_text()
assert 'not motion_key.is_empty()' in visual and 'atk_anim.has_state(motion_key)' in visual
director = (root / 'Scripts/Mutants/AttackDirector.gd').read_text()
assert 'VFX_INTERVAL: float = 1.0 / 30.0' in director
assert 'sample(next_time, refresh_effect)' in director and 'if refresh_effect:\n\t\teffect.sample(elapsed)' in director
assert 'elapsed < release_time and next_time >= release_time' in director
assert 'elapsed < impact_time and next_time >= impact_time' in director
assert 'slot.global_position = MoveChoreography.position_at' in director and 'and not contact_sent:' in director
assert 'func sample(seconds: float, refresh_effect: bool = true)' in director
composer = (root / 'Scripts/Mutants/AttackVFXComposer.gd').read_text()
blade = composer.split('func _blade(', 1)[1].split('\nfunc ', 1)[0]
assert 'range(1, 13)' in blade and 'float(i) / 12' in blade
print('PASS: retired catalog/save guards, empty attack fallback, loaner path and reduced attack VFX work (static only)')
