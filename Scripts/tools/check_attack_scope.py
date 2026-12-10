#!/usr/bin/env python3
"""Scope/data guards for the approved heavy-attack pass, not visual signoff."""
import json
import subprocess
from pathlib import Path
from check_cheester_runtime import functions

ROOT = Path(__file__).resolve().parents[2]
BASELINE = '44fdf71'


def before(path):
    return subprocess.check_output(['git', 'show', f'{BASELINE}:{path}'], cwd=ROOT, text=True)


def main():
    for path in ['TurnManager.gd', 'CharacterStats.gd', 'GameManager.gd', 'Scripts/Managers/SaveManager.gd', 'Scripts/Mutants/RigDefeatDebris.gd']:
        assert (ROOT/path).read_text() == before(path), path
    print('PASS: damage/element/status/turn/mana rules, progression, save writer and grouped defeat implementation unchanged')
    # Authorized arena composition follow-up: environment, feet and compact world meters.
    # The stricter approved-attack/VFX byte guard is check_playable_scope.py.
    allowed = {
        'CombatScene.gd': {'_setup_combat_ui', '_layout_combat_hud_regions', '_set_combat_buttons_enabled', '_update_action_buttons', '_pick_player_squad_mutants', '_setup_arena_floor_referee_and_lights', '_setup_team_sprites', '_attach_floating_fighter_bar', '_apply_fighter_scale', '_layout_fighter_card', '_make_fighter_card', '_ready'},
        'Scripts/Managers/CombatVisualController.gd': {'play_attack_sequence'},
    }
    total = 0
    for path, exceptions in allowed.items():
        old, new = functions(before(path)), functions((ROOT/path).read_text())
        for name, body in old.items():
            if name not in exceptions:
                assert new.get(name) == body, (path, name)
                total += 1
    print(f'PASS: {total} existing scene/controller functions untouched outside explicit selector/choreography hooks')
    for path in ['Data/mutants.json', 'Data/game_data.json']:
        old = json.loads(before(path));new = json.loads((ROOT/path).read_text())
        for key in old:
            if key != 'mutants':assert new[key] == old[key], (path,key)
        assert len(old['mutants']) == len(new['mutants'])
        for previous,current in zip(old['mutants'],new['mutants']):
            for key,value in previous.items():
                if key != 'gene_attacks':assert current[key] == value,(path,previous['id'],key)
            if 'gene_attacks' not in previous:continue
            assert [(m['id'],m['gene']) for m in previous['gene_attacks']] == [(m['id'],m['gene']) for m in current['gene_attacks']]
            assert all(m['status']=='animated' for m in current['gene_attacks'])
    print('PASS: catalogs preserve identities, rarity, genes, all stats and all unrelated data; only approved attack contracts updated')
    for folder,filename,expected in [('Cheester','Cheester_Motion.json',2),('CrystallineSovereign','Sovereign_Motion.json',4)]:
        path=f'Assets/Mutants/{folder}/{filename}'
        old=json.loads(before(path));new=json.loads((ROOT/path).read_text())
        for name,spec in old['animations'].items():
            if not name.startswith('attack') and not (folder == 'CrystallineSovereign' and name == 'flex'):assert new['animations'][name] == spec,(folder,name)
        attacks={k:v for k,v in new['animations'].items() if k.startswith('attack_')}
        assert len(attacks)==expected
        assert len({v['gene'] for v in attacks.values()})==expected
        for key,spec in attacks.items():
            assert 30 <= spec['frames'] <= 72 and 0 < spec['release'] <= spec['impact'] < spec['frames']
            assert spec['poses'][0]['frame']==0 and spec['poses'][-1]['frame']==spec['frames']
            assert max(len(p['bones']) for p in spec['poses']) >= 6
            assert spec['interpolation']=='linear'
            assert spec['socket'] and len(spec['tip'])==2
            if spec['gene'] in ['Prism','Aether'] and folder=='CrystallineSovereign':assert spec['equipment']=='sword'
        print(f'PASS: {folder} {expected} explicit full-body attack timelines; idle/hurt/compact defeat preserved (Sovereign personality follow-up checked by check_playable_scope.py)')
    print('Run all Godot test suites and review moving joints/VFX graphically; these checks do not certify appearance.')


if __name__=='__main__':main()
