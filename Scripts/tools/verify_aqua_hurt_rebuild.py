#!/usr/bin/env python3
"""Static-only contract; runtime and visual review remain necessary."""
import json, subprocess
from pathlib import Path
from motion_files import load_motion
root = Path(__file__).resolve().parents[2]
path = 'Assets/Mutants/Aqua/Aqua_Motion.json'
d = load_motion(root / path)
old = json.loads(subprocess.check_output(['git', 'show', '3cda76d:' + path], cwd=root))
for name, clip in old['animations'].items():
    if name != 'hurt': assert d['animations'][name] == clip, name
for name in ('idle', 'flex', 'attack_aqua'):
    raw = subprocess.check_output(['git', 'show', f'3cda76d:Assets/Mutants/Aqua/Animations/{name}.json'], cwd=root)
    assert d['animations'][name] == json.loads(raw), name
for key, value in old.items():
    if key not in ('animations', 'animation_files'): assert d[key] == value, key
c = d['animations']['hurt']
assert (c['frames'], c['fps'], c['loop']) == (18, 24, False)
assert [p['frame'] for p in c['poses']] == [0, 1, 3, 5, 7, 9, 12, 15, 17, 18]
assert c['poses'][0]['bones'] == c['poses'][-1]['bones'] == {}
for pose in c['poses']:
    assert set(pose['bones']) <= {'head', 'arm_l', 'arm_r', 'gill_l', 'gill_r', 'tail'}
    assert all(abs(track['angle']) <= 5 for track in pose['bones'].values())
parts = json.loads((root / 'Assets/Mutants/Aqua/Aqua_Rig.json').read_text())['parts']
assert parts['orb']['parent'] == 'arm_l' and parts['arm_l']['parent'] == 'torso'
assert parts['gill_l']['parent'] == parts['gill_r']['parent'] == 'head'
rig = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("' + d['animation_files']['hurt'] + '")' in rig
section = rig.split('if bool(settings.get("aqua_idle_field", false)):', 1)[1].split('if bool(settings.get("aqua_ambient", false)):', 1)[0]
assert 'AquaHurtField.gd' in section and '_aqua_hurt_field.call("setup", master_size)' in section
assert '_aqua_hurt_field.call("sample", state, elapsed)' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
field = (root / 'Scripts/Mutants/AquaHurtField.gd').read_text()
assert 'visible = animation_state == "hurt"' in field and '1.0 - smoothstep(.04, .6, elapsed)' in field
print('PASS: split Aqua hurt, scoped ripple, preserved clips and shared ash timeline (static only)')
