#!/usr/bin/env python3
"""Offline checks of split clip registration, timing, scope and resources."""
import json
from pathlib import Path
from motion_files import load_motion
root = Path(__file__).resolve().parents[2]
rel = Path('Assets/Mutants/Cheester/Cheester_Motion.json')
manifest = json.loads((root / rel).read_text())
clips = load_motion(root / rel)['animations']
expected = {'idle', 'flex', 'attack_mecha', 'attack_terra', 'hurt'}
assert set(manifest['animation_files']) == expected
assert not (set(manifest['animations']) & expected)
loader = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
for name, uri in manifest['animation_files'].items():
    assert uri == f'res://Assets/Mutants/Cheester/Animations/{name}.json'
    assert f'preload("{uri}")' in loader
    clip = clips[name]
    assert clip['fps'] > 0 and clip['poses'][0]['frame'] == 0
    assert clip['poses'][-1]['frame'] == clip['frames']
    frames = [p['frame'] for p in clip['poses']]
    assert frames == sorted(set(frames))
assert set(clips) == {'idle','flex','attack','attack_mecha','attack_terra','hurt','defeat'}
assert 'settings.get("animation_files", {})' in loader and 'motions.has(key)' in loader
slam = clips['attack_terra']
assert (slam['frames'], slam['fps'], slam['release'], slam['impact']) == (52, 24, 24, 30)
assert slam['delivery'] == 'ground_wave' and slam['vfx_style'] == 'cheester_rindquake'
vfx = (root / 'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert '_cheese and str(spec.get("vfx_style", "")) == "cheester_rindquake"' in vfx
assert '_cheester_rindquake_wave(home, target, release, contact)' in vfx
assert '_cheester_rindquake_impact(target, age)' in vfx
print('PASS: five separately registered clips, original inline compatibility, Rindquake timing and scoped VFX (static only)')
