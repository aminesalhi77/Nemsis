#!/usr/bin/env python3
"""Static-only contract; engine and visual review remain necessary."""
import json, subprocess
from pathlib import Path
from motion_files import load_motion
root = Path(__file__).resolve().parents[2]
path = 'Assets/Mutants/Terra/Terra_Motion.json'
d = load_motion(root / path)
old = json.loads(subprocess.check_output(['git', 'show', '38706c0:' + path], cwd=root))
for name, clip in old['animations'].items():
    if name not in ('attack_terra', 'hurt'): assert d['animations'][name] == clip, name
for name in ('idle', 'flex'):
    raw = subprocess.check_output(['git', 'show', f'38706c0:Assets/Mutants/Terra/Animations/{name}.json'], cwd=root)
    assert d['animations'][name] == json.loads(raw), name
for key, value in old.items():
    if key not in ('animations', 'animation_files'): assert d[key] == value, key
c = d['animations']['attack_terra']
assert (c['frames'], c['fps'], c['release'], c['impact'], c['sustain_end']) == (52, 24, 15, 24, 27)
assert (c['gene'], c['delivery'], c['socket'], c['tip'], c['loop'], c['interpolation'], c['vfx_style']) == ('Terra', 'ground_wave', 'fist_r', [35, 50], False, 'linear', 'terra_faultline_slam')
assert [p['frame'] for p in c['poses']] == [0, 5, 10, 14, 15, 18, 21, 24, 27, 34, 42, 48, 52]
assert c['poses'][0]['bones'] == c['poses'][-1]['bones'] == {}
for pose in c['poses']:
    assert set(pose['bones']) <= {'head', 'arm_r', 'fist_r', 'tail'}
    assert all(abs(track['angle']) <= 6 for track in pose['bones'].values())
parts = json.loads((root / 'Assets/Mutants/Terra/Terra_Rig.json').read_text())['parts']
assert parts['fist_r']['parent'] == 'arm_r' and parts['arm_r']['parent'] == 'shoulder_r' and parts['head']['parent'] == 'torso'
rig = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("' + d['animation_files']['attack_terra'] + '")' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
fx = (root / 'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'if _terra:\n\t\t\t_terra_faultline(home, target, release, contact)\n\t\t\tif str(spec.get("vfx_style", "")) == "terra_faultline_slam":\n\t\t\t\t_terra_slam_teeth(home, target, release, contact)' in fx
section = fx.split('func _terra_slam_teeth(', 1)[1].split('func _terra_faultline(', 1)[0]
assert 'age: float = _time - lerpf(release, contact, u)' in section and 'start.lerp(target, u)' in section
assert 'vfx_style' not in d['animations']['attack']
move = (root / 'Scripts/Mutants/MoveChoreography.gd').read_text()
assert 'if delivery not in ["melee", "leap"]:\n\t\treturn home' in move and 'delivery in ["ground_wave", "leap"]' in move
director = (root / 'Scripts/Mutants/AttackDirector.gd').read_text()
assert 'and not contact_sent:' in director and 'contact_sent = true' in director
print('PASS: split Faultline Slam, scoped timed teeth and ground-wave contact contract (static only)')
