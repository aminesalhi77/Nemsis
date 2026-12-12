#!/usr/bin/env python3
"""Static-only contract; runtime and visual review remain necessary."""
import json, subprocess
from pathlib import Path
from motion_files import load_motion
root = Path(__file__).resolve().parents[2]
path = 'Assets/Mutants/Mecha/Mecha_Motion.json'
d = load_motion(root / path)
old = json.loads(subprocess.check_output(['git', 'show', '22124a2:' + path], cwd=root))
for name, clip in old['animations'].items():
    if name != 'hurt': assert d['animations'][name] == clip, name
for name in ('idle', 'flex', 'attack_mecha'):
    raw = subprocess.check_output(['git', 'show', f'22124a2:Assets/Mutants/Mecha/Animations/{name}.json'], cwd=root)
    assert d['animations'][name] == json.loads(raw), name
for key, value in old.items():
    if key not in ('animations', 'animation_files'): assert d[key] == value, key
c = d['animations']['hurt']
assert (c['frames'], c['fps'], c['loop']) == (20, 24, False)
assert [p['frame'] for p in c['poses']] == [0, 1, 3, 6, 8, 10, 14, 17, 19, 20]
assert c['poses'][0]['bones'] == c['poses'][-1]['bones'] == {}
for pose in c['poses']:
    assert set(pose['bones']) <= {'head', 'arm_l', 'arm_r', 'gear_head', 'gear_shoulder'}
    assert all(abs(track['angle']) <= (10 if name.startswith('gear_') else 5) for name, track in pose['bones'].items())
parts = json.loads((root / 'Assets/Mutants/Mecha/Mecha_Rig.json').read_text())['parts']
assert parts['fist_l']['parent'] == 'arm_l' and parts['fist_r']['parent'] == 'arm_r'
assert parts['gear_head']['parent'] == 'head' and parts['gear_shoulder']['parent'] == 'shoulder_l'
rig = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("' + d['animation_files']['hurt'] + '")' in rig
section = rig.split('if bool(settings.get("mecha_idle_field", false)):', 1)[1].split('if bool(settings.get("mecha_ambient", false))', 1)[0]
assert 'MechaHurtField.gd' in section and '_mecha_hurt_field.call("setup", master_size)' in section
assert '_mecha_hurt_field.call("sample", state, elapsed)' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
field = (root / 'Scripts/Mutants/MechaHurtField.gd').read_text()
assert 'visible = animation_state == "hurt"' in field and '1.0 - smoothstep(.04, .65, elapsed)' in field
print('PASS: split Mecha hurt, scoped circuit ripple, preserved clips and shared ash timeline (static only)')
