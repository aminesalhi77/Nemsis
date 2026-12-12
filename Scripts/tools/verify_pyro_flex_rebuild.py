#!/usr/bin/env python3
"""Static-only personality contract; visuals and runtime need PC review."""
import json, subprocess
from pathlib import Path
from motion_files import load_motion
root = Path(__file__).resolve().parents[2]
path = 'Assets/Mutants/Pyro/Pyro_Motion.json'
d = load_motion(root / path)
old = json.loads(subprocess.check_output(['git', 'show', '7ec0c5d:' + path], cwd=root))
for name, clip in old['animations'].items():
    if name not in ('flex', 'attack_pyro', 'hurt'): assert d['animations'][name] == clip, name
raw = subprocess.check_output(['git', 'show', '7ec0c5d:Assets/Mutants/Pyro/Animations/idle.json'], cwd=root)
assert d['animations']['idle'] == json.loads(raw)
for key, value in old.items():
    if key not in ('animations', 'animation_files'): assert d[key] == value, key
assert d['animation_files']['idle'] == old['animation_files']['idle']
c = d['animations']['flex']
assert (c['frames'], c['fps'], c['loop'], c['personality'], c['interpolation']) == (108, 24, False, True, 'linear')
assert [p['frame'] for p in c['poses']] == [0, 12, 24, 36, 44, 52, 65, 78, 96, 108]
assert c['poses'][0]['bones'] == c['poses'][-1]['bones']
for pose in c['poses']:
    assert set(pose['bones']) == {'head', 'jaw', 'arm_l', 'arm_r', 'tail', 'orb'}
    for part in ('head', 'arm_l', 'arm_r', 'tail'): assert abs(pose['bones'][part]['angle']) <= 5
    assert 0 <= pose['bones']['jaw']['angle'] <= 12
assert c['poses'][4]['bones']['orb']['scale'][0] < .1 and c['poses'][-2]['bones']['orb']['scale'] == [1, 1]
parts = json.loads((root / 'Assets/Mutants/Pyro/Pyro_Rig.json').read_text())['parts']
assert parts['orb']['parent'] == 'arm_r' and parts['jaw']['parent'] == 'head'
rig = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("' + d['animation_files']['flex'] + '")' in rig and d['pyro_flex_field']
assert 'if bool(settings.get("pyro_flex_field", false)):' in rig
assert '_pyro_flex_field.call("sample", state, elapsed)' in rig
assert 'material.set_shader_parameter("cooling", 0.0)' in rig
assert '0.0 if state == "defeat" else 1.0 + flare' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
field = (root / 'Scripts/Mutants/PyroFlexField.gd').read_text()
assert 'visible = animation_state == "flex"' in field and 'smoothstep(1.65, 2.2, elapsed)' in field
print('PASS: split Pyro personality, scoped flare, preserved clips and suppressed legacy defeat effects (static only)')
