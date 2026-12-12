#!/usr/bin/env python3
"""Static-only hurt contract; runtime and visuals need PC review."""
import json, subprocess
from pathlib import Path
from motion_files import load_motion
root = Path(__file__).resolve().parents[2]
path = 'Assets/Mutants/Pyro/Pyro_Motion.json'
d = load_motion(root / path)
old = json.loads(subprocess.check_output(['git', 'show', 'd6f66e8:' + path], cwd=root))
for name, clip in old['animations'].items():
    if name != 'hurt': assert d['animations'][name] == clip, name
for name in ('idle', 'flex', 'attack_pyro'):
    raw = subprocess.check_output(['git', 'show', f'd6f66e8:Assets/Mutants/Pyro/Animations/{name}.json'], cwd=root)
    assert d['animations'][name] == json.loads(raw), name
for key, value in old.items():
    if key not in ('animations', 'animation_files'): assert d[key] == value, key
for key, value in old['animation_files'].items(): assert d['animation_files'][key] == value
c = d['animations']['hurt']
assert (c['frames'], c['fps'], c['loop'], c['interpolation']) == (22, 24, False, 'linear')
assert [p['frame'] for p in c['poses']] == [0, 2, 4, 7, 10, 14, 18, 20, 22]
assert c['poses'][0]['bones'] == c['poses'][-1]['bones'] == {}
for pose in c['poses']:
    assert set(pose['bones']) <= {'head', 'arm_l', 'arm_r', 'tail', 'jaw'}
    assert all(abs(track['angle']) <= 5 for track in pose['bones'].values())
parts = json.loads((root / 'Assets/Mutants/Pyro/Pyro_Rig.json').read_text())['parts']
assert parts['head']['parent'] == parts['arm_l']['parent'] == parts['arm_r']['parent'] == 'torso'
assert parts['orb']['parent'] == 'arm_r' and parts['jaw']['parent'] == 'head' and parts['tail']['parent'] == 'root'
rig = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("' + d['animation_files']['hurt'] + '")' in rig and d['pyro_hurt_field']
assert 'if bool(settings.get("pyro_hurt_field", false)):' in rig and '_pyro_hurt_field.call("sample", state, elapsed)' in rig
assert 'material.set_shader_parameter("cooling", 0.0)' in rig and '0.0 if state == "defeat" else 1.0 + flare' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
field = (root / 'Scripts/Mutants/PyroHurtField.gd').read_text()
assert 'visible = animation_state == "hurt"' in field and '1.0 - smoothstep(.05, .7, elapsed)' in field
print('PASS: split Pyro hurt, scoped cinder burst, preserved clips and shared ash timeline (static only)')
