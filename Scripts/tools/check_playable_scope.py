#!/usr/bin/env python3
"""Scope/data guard for personality + owned squad readiness. Not visual signoff."""
import json
import subprocess
from pathlib import Path
from check_cheester_runtime import functions

ROOT = Path(__file__).resolve().parents[2]
BASELINE = 'c3832e6'


def before(path):
    return subprocess.check_output(['git', 'show', f'{BASELINE}:{path}'], cwd=ROOT)


def main():
    preserved = [
        'GameManager.gd', 'TurnManager.gd', 'CharacterStats.gd',
        'Scripts/Managers/SaveManager.gd', 'Scenes/UI/RosterUI.gd', 'Scenes/UI/MainMenu.gd',
        'Scenes/UI/MainMenu.tscn', 'Scenes/UI/MutantDetailUI.gd',
        'Scenes/combat_scene.tscn', 'Data/mutants.json', 'Data/game_data.json',
        'CombatSpriteAnimator.gd', 'Scripts/Managers/CombatVisualController.gd',
        'Scripts/Mutants/AttackDirector.gd', 'Scripts/Mutants/MoveChoreography.gd',
        'Scripts/Mutants/MutantMoves.gd', 'Scripts/Mutants/MutantVisuals.gd',
        'Scripts/Mutants/AttackVFX.gd', 'Scripts/Mutants/AttackVFXComposer.gd',
        'Scripts/Mutants/RigDefeatDebris.gd',
        'Assets/Mutants/Cheester/Cheester_Motion.json',
        'Assets/Mutants/Cheester/Cheester_Rig.json',
        'Assets/Mutants/CrystallineSovereign/Sovereign_Rig.json',
    ]
    for path in preserved:
        assert (ROOT/path).read_bytes() == before(path), path
    print(f'PASS: {len(preserved)} rules/save/ownership/catalog/menu/rig/attack/VFX files byte-identical to approved {BASELINE}')
    allowed_functions = {
        'CombatScene.gd': {'_pick_player_squad_mutants', '_ready', '_layout_combat_hud_regions', '_setup_arena_floor_referee_and_lights', '_setup_team_sprites', '_attach_floating_fighter_bar', '_apply_fighter_scale', '_layout_fighter_card', '_make_fighter_card', '_setup_combat_ui'},
        'Main.gd': {'go_to_combat'},
        'Scripts/Mutants/MutantRig.gd': {'play'},
        'Scripts/Mutants/CheesterStudio.gd': {'_process'},
    }
    # Explicitly authorized CombatScene presentation hooks only: HUD layout/skin,
    # environment placement/lighting, formation/scaling and compact world meters.
    unchanged = 0
    for path, allowed in allowed_functions.items():
        old = functions(before(path).decode())
        new = functions((ROOT/path).read_text())
        for name, body in old.items():
            if name not in allowed:
                assert body == new.get(name), (path, name)
                unchanged += 1
    # Exactly one added line prioritizes the selected owned instances. Standard
    # draft sorting/fallback/count/stat-copy/replay/opponents remain untouched.
    path = 'CombatScene.gd'
    body = functions((ROOT/path).read_text())['_pick_player_squad_mutants']
    assert body.replace('\towned_dicts = ArenaSquad.prioritize(owned_dicts)\n', '') == functions(before(path).decode())['_pick_player_squad_mutants']
    ready = functions((ROOT/path).read_text())['_ready']
    ready = ready.replace('if _initial_player_dicts.size() < 3:', 'if _initial_player_dicts.size() < 3 or _initial_enemy_dicts.size() < 3:')
    ready = ready.replace('\tif _initial_enemy_dicts.size() < 3:\n', '')
    assert ready == functions(before(path).decode())['_ready'], 'unexpected combat startup change'
    print(f'PASS: {unchanged} existing functions unchanged; draft prioritizes owned selection, independently drafts opponents')
    main_functions = functions((ROOT/'Main.gd').read_text())
    launch = main_functions['_start_combat'].replace('func _start_combat(replay_context: Dictionary = {}, player_squad: Array[Dictionary] = []) -> void:', 'func go_to_combat(replay_context: Dictionary = {}) -> void:')
    launch = launch.replace('\t\tif replay_context.is_empty() and not player_squad.is_empty():\n\t\t\tcurrent_scene.configure_player_squad(player_squad)\n', '')
    assert launch == functions(before('Main.gd').decode())['go_to_combat'], 'unexpected saving/loading/battle routing change'
    path = 'Assets/Mutants/CrystallineSovereign/Sovereign_Motion.json'
    old = json.loads(before(path)); new = json.loads((ROOT/path).read_text())
    for key in old:
        if key != 'animations': assert old[key] == new[key], key
    for name, spec in old['animations'].items():
        if name != 'flex': assert new['animations'][name] == spec, name
    assert set(new['animations']) - set(old['animations']) == {'taunt_crown', 'taunt_appraisal'}
    bones = set(json.loads((ROOT/'Assets/Mutants/CrystallineSovereign/Sovereign_Rig.json').read_text())['parts']) | {'root'}
    for key in new['animations']['flex']['variants']:
        spec = new['animations'][key]
        assert spec['personality'] and spec['frames'] == 72 and spec['fps'] == 24 and not spec['loop']
        assert 'impact' not in spec and 'gene' not in spec
        assert spec['poses'][0] == {'frame': 0, 'bones': {}}
        assert spec['poses'][-1] == {'frame': 72, 'bones': {}}
        assert [p['frame'] for p in spec['poses']] == sorted({p['frame'] for p in spec['poses']})
        for pose in spec['poses']:
            assert set(pose['bones']) <= bones
            assert not ({'root', 'hip', 'thigh_l', 'thigh_r', 'shin_l', 'shin_r', 'boot_l', 'boot_r'} & set(pose['bones'])), 'taunt must keep feet anchored'
    print('PASS: only dragon personality replaced/extended; every approved attack, idle, hurt and compact defeat preserved')
    layer = 'Scripts/Mutants/AttackVFXLayer.gd'
    expected = before(layer).decode().replace('\t\t\t\tdraw_polygon(command["points"], command["colors"])', '\t\t\t\t# Variable frame times can hit a final subpixel/zero-area facet\n\t\t\t\t# between authored samples. Cull it before CanvasItem triangulates.\n\t\t\t\tif not Geometry2D.triangulate_polygon(command["points"]).is_empty():\n\t\t\t\t\tdraw_polygon(command["points"], command["colors"])')
    assert (ROOT/layer).read_text() == expected, 'VFX renderer change beyond degenerate-facet guard'
    print('PASS: approved VFX renderer unchanged except culling non-triangulable fading facets')
    # No exhibition fixtures, extra menu routing or auto-granted named fighters.
    assert not (ROOT/'Scripts/Mutants/FeaturedArena.gd').exists()
    assert not list((ROOT/'Scenes/Dev').glob('FeaturedDuel*'))
    changed = subprocess.check_output(['git', 'diff', '--name-only', BASELINE], cwd=ROOT, text=True).splitlines()
    assert not any(p.startswith('Assets/') and p not in (path, 'Assets/UI/Fonts/GameFont_Bold.ttf.import') and not p.startswith(('Assets/UI/Squad/', 'Assets/UI/ReferenceSkin/', 'Assets/Characters/Referee/')) for p in changed), 'unrequested art/VFX change'
    from PIL import Image
    import numpy as np
    assets = ROOT/'Assets/UI/Squad'
    for filename in ['Squad_Panel.png', 'Squad_Start_Button.png', 'Squad_Button_Blue.png']:
        image = Image.open(assets/filename)
        assert image.mode == 'RGBA'
        rgba = np.asarray(image)
        assert rgba[0,:,3].max() == rgba[-1,:,3].max() == 0
        assert rgba[:,0,3].max() == rgba[:,-1,3].max() == 0
        assert not (((rgba[:,:,0] > 180) & (rgba[:,:,2] > 180) & (rgba[:,:,1] < 80)) & (rgba[:,:,3] > 20)).any(), filename
        assert Path(str(assets/filename)+'.import').exists()
    assert (assets/'Source/.gdignore').exists()
    print('PASS: original generated UI plates keyed/despilled with transparent borders; raw sources excluded from engine imports')
    assets = ROOT/'Assets/UI/ReferenceSkin'
    extracted = list(assets.glob('*.png'))
    assert len(extracted) == 22
    for image_path in extracted:
        rgba = np.asarray(Image.open(image_path))
        assert rgba.shape[2] == 4
        assert not (((rgba[:,:,0] > 180) & (rgba[:,:,2] > 180) & (rgba[:,:,1] < 80)) & (rgba[:,:,3] > 20)).any(), image_path
        assert Path(str(image_path)+'.import').exists()
    aura_path = 'Scripts/Managers/CombatAuraNode.gd'
    original_aura = functions(before(aura_path).decode())
    current_aura = functions((ROOT/aura_path).read_text())
    for name, body in original_aura.items():
        if name != '_draw': assert body == current_aura.get(name), name
    print('PASS: all 22 reference-derived plates/rims/glyphs have import sidecars and no opaque magenta')
    print('PASS: no fixed matchup, featured mode, main-menu replacement, character-art changes or ownership grants')
    print('Run test_playable_mutants.gd plus all existing Godot suites; headless results are not appearance approval.')


if __name__ == '__main__': main()
