#!/usr/bin/env python3
"""Static-only contract; runtime and visual review remain necessary."""
import json, subprocess
from pathlib import Path
from motion_files import load_motion
root = Path(__file__).resolve().parents[2]
path = 'Assets/Mutants/Terra/Terra_Motion.json'
d = load_motion(root / path)
old = json.loads(subprocess.check_output(['git', 'show', '9f72e06:' + path], cwd=root))
for name, clip in old['animations'].items():
    if name != 'hurt': assert d['animations'][name] == clip, name
for name in ('idle', 'flex', 'attack_terra'):
    raw = subprocess.check_output(['git', 'show', f'9f72e06:Assets/Mutants/Terra/Animations/{name}.json'], cwd=root)
    assert d['animations'][name] == json.loads(raw), name
for key, value in old.items():
    if key not in ('animations', 'animation_files'): assert d[key] == value, key
c = d['animations']['hurt']
assert (c['frames'], c['fps'], c['loop']) == (20, 24, False)
assert [p['frame'] for p in c['poses']] == [0, 1, 3, 6, 8, 10, 14, 17, 19, 20]
assert c['poses'][0]['bones'] == c['poses'][-1]['bones'] == {}
for pose in c['poses']:
    assert set(pose['bones']) <= {'head', 'arm_l', 'arm_r', 'fist_l', 'fist_r', 'tail'}
    assert all(abs(track['angle']) <= 5 for track in pose['bones'].values())
parts = json.loads((root / 'Assets/Mutants/Terra/Terra_Rig.json').read_text())['parts']
assert parts['fist_l']['parent'] == 'arm_l' and parts['fist_r']['parent'] == 'arm_r'
assert parts['arm_l']['parent'] == 'shoulder_l' and parts['arm_r']['parent'] == 'shoulder_r'
rig = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("' + d['animation_files']['hurt'] + '")' in rig
section = rig.split('if bool(settings.get("terra_idle_field", false)):', 1)[1].split('if bool(settings.get("terra_ambient", false)):', 1)[0]
assert 'TerraHurtField.gd' in section and '_terra_hurt_field.call("setup", master_size)' in section
assert '_terra_hurt_field.call("sample", state, elapsed)' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
field = (root / 'Scripts/Mutants/TerraHurtField.gd').read_text()
assert 'visible = animation_state == "hurt"' in field and '1.0 - smoothstep(.04, .65, elapsed)' in field
print('PASS: split Terra hurt, scoped ripple, preserved clips and shared ash timeline (static only)')
