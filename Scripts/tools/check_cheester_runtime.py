#!/usr/bin/env python3
"""Offline guards, NOT proof of engine rendering. See GDScript runtime tests too."""
from pathlib import Path
import json
import hashlib
import re
import subprocess

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
BASE = ROOT / "Assets/Mutants/Cheester"


def functions(source):
    # Compare whole top-level function bodies; ignore inter-function comments.
    matches = list(re.finditer(r"^(?:static )?func (\w+)\(", source, re.M))
    out = {}
    for i, match in enumerate(matches):
        end = matches[i + 1].start() if i + 1 < len(matches) else len(source)
        lines = source[match.start():end].splitlines()
        while lines and (not lines[-1].strip() or lines[-1].startswith('#') or lines[-1].startswith('@')):
            lines.pop()
        out[match.group(1)] = '\n'.join(lines)
    return out


def main():
    manifest = json.loads((BASE / "Cheester_Rig.json").read_text())
    motion = json.loads((BASE / "Cheester_Motion.json").read_text())
    approved = json.loads(subprocess.check_output(['git', 'show', 'da72a9b:Assets/Mutants/Cheester/Cheester_Motion.json'], cwd=ROOT, text=True))
    for name in ['idle', 'hurt', 'flex']:
        assert motion['animations'][name] == approved['animations'][name], f'Unrequested motion change: {name}'
    for key in approved:
        if key != 'animations':
            assert motion[key] == approved[key], f'Unrequested art/rig calibration change: {key}'
    assert motion['animations']['defeat']['breakup']['frame'] == 30
    print('PASS: idle/hurt/flex and approved rig/art calibration unchanged from merged PR32')
    bones = set(manifest['parts']) | {'root'}
    assert len(manifest['parts']) == 18
    for name, spec in motion['animations'].items():
        frames = [p['frame'] for p in spec['poses']]
        assert frames == sorted(set(frames)), name
        assert frames[0] == 0 and frames[-1] == spec['frames'], name
        assert spec['fps'] > 0
        if name == 'attack':
            assert spec['impact'] in frames and 0 < spec['impact'] < spec['frames']
        for pose in spec['poses']:
            assert set(pose['bones']) <= bones
            for channels in pose['bones'].values():
                assert all(x > 0 for x in channels.get('scale', [1, 1]))
    assert {k: v['frames'] for k, v in motion['animations'].items()} == {
        'idle': 36, 'attack': 36, 'attack_mecha': 36, 'attack_terra': 52, 'hurt': 10, 'defeat': 60, 'flex': 48}
    for info in manifest['parts'].values():
        src = BASE / info['image']
        padded = BASE / 'Overlap' / src.name
        assert padded.exists() and Path(str(padded) + '.import').exists()
        overlap = Image.open(padded)
        runtime = motion['runtime_parts'][next(n for n, p in manifest['parts'].items() if p is info)]
        assert overlap.size == tuple(runtime['size'])
    master = Image.open(BASE / manifest['master']).convert('RGBA')
    assembled = Image.new('RGBA', master.size)
    for part in sorted(motion['runtime_parts'].values(), key=lambda part: part['z']):
        assembled.alpha_composite(Image.open(BASE / part['image']).convert('RGBA'), tuple(part['origin']))
    expected = np.array(master)[:, :, 3] > 128
    actual = np.array(assembled)[:, :, 3] > 128
    iou = float((expected & actual).sum()) / float((expected | actual).sum())
    assert iou >= 0.999 and not (expected & ~actual).any(), f'Runtime bind silhouette: {iou}'
    print(f'PASS: smooth runtime bind silhouette IoU {iou:.4f}, no uncovered master pixels')
    assert not (ROOT / 'Assets/Mutants/Sheets').exists()
    for path in list(ROOT.rglob('*.gd')) + list(ROOT.rglob('*.tscn')):
        if '.godot' in path.parts:
            continue
        text = path.read_text()
        assert 'Assets/Mutants/Sheets' not in text, path
        for resource in re.findall(r'(?:preload|load)\("(res://[^"%]+)"\)', text):
            assert (ROOT / resource[6:]).exists(), (path, resource)
    import_count = 0
    for path in (ROOT / 'Assets').rglob('*.png.import'):
        text = path.read_text()
        uri = re.search(r'source_file="([^"\n]+)"', text)[1]
        cache = re.search(r'^path="([^"\n]+)"', text, re.M)[1]
        expected_cache = 'res://.godot/imported/' + uri.rsplit('/', 1)[-1] + '-' + hashlib.md5(uri.encode()).hexdigest() + '.ctex'
        assert cache == expected_cache, f'Incorrect import path hash: {path}'
        import_count += 1
    print(f'PASS: {import_count} texture import paths use Godot full-URI hash')
    # Preserve gameplay methods byte-for-byte against the merged asset handoff.
    # Only art resolvers/setup/cropping are allowed to differ in these files.
    # Authorized arena composition follow-up: environment, feet and compact world meters.
    # The stricter approved-attack/VFX byte guard is check_playable_scope.py.
    allowed = {
        'CharacterStats.gd': {'resolve_sheet_prefix', 'get_sheet_path_for_state'},
        'CombatScene.gd': {'_ready', '_pick_player_squad_mutants', '_setup_arena_floor_referee_and_lights', '_setup_team_sprites', '_attach_floating_fighter_bar', '_apply_fighter_scale', '_layout_fighter_card', '_make_fighter_card', '_configure_animator_sheets', '_show_combat_result', '_layout_combat_hud_regions', '_build_combat_hud', '_setup_combat_ui', '_set_combat_buttons_enabled', '_update_action_buttons'},
        'Scripts/Managers/CombatVisualController.gd': {
            'load_mutant_sheet_set', '_load_state_sheet', '_attach_fighter_visuals', 'play_attack_sequence',
            '_needs_runtime_key', '_make_portrait'},
        'UIManager.gd': {'_build_commander_portrait_texture'},
        'Scenes/UI/RosterUI.gd': {'_get_cropped_mutant_avatar'},
        'Scenes/UI/MutantDetailUI.gd': {
            '_build_ui', '_fit_portrait', '_bind_animated_portrait', 'show_mutant_detail', 'hide_detail'},
        'Scenes/UI/VSIntroScreen.gd': {'_populate_side', '_resolve_sheet'},
    }
    unchanged = 0
    for filename, exceptions in allowed.items():
        before = functions(subprocess.check_output(['git', 'show', 'e2f70a9:' + filename], cwd=ROOT, text=True))
        after = functions((ROOT / filename).read_text())
        for name, body in before.items():
            if name not in exceptions:
                assert after.get(name) == body, f'Unexpected function change: {filename}:{name}'
                unchanged += 1
    print(f'PASS: motion data, 18 overlap assets, no runtime sheet references, {unchanged} unchanged non-art functions')
    print('Offline guards only. Run Scripts/tests/test_cheester_rig.gd in Godot for runtime proof.')


if __name__ == '__main__':
    main()
