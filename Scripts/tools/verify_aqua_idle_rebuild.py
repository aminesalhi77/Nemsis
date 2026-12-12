#!/usr/bin/env python3
"""Static-only guard; runtime and visuals require PC review."""
import json, subprocess
from pathlib import Path
from motion_files import load_motion
root = Path(__file__).resolve().parents[2]
path = 'Assets/Mutants/Aqua/Aqua_Motion.json'
d = load_motion(root / path)
old = json.loads(subprocess.check_output(['git', 'show', '2ef5569:' + path], cwd=root))
for name, clip in old['animations'].items():
    if name not in ('idle', 'flex', 'attack_aqua', 'hurt'):
        assert d['animations'][name] == clip, name
for key, value in old.items():
    if key != 'animations':
        assert d[key] == value, key
c = d['animations']['idle']
assert (c['frames'], c['fps'], c['loop'], c['interpolation']) == (144, 24, True, 'linear')
assert [p['frame'] for p in c['poses']] == list(range(0, 145, 12))
assert c['poses'][0]['bones'] == c['poses'][-1]['bones']
for pose in c['poses']:
    assert set(pose['bones']) == {'head', 'gill_l', 'gill_r', 'arm_l', 'arm_r', 'tail'}
    assert all(abs(track['angle']) <= 2.3 for track in pose['bones'].values())
parts = json.loads((root / 'Assets/Mutants/Aqua/Aqua_Rig.json').read_text())['parts']
assert parts['head']['parent'] == 'torso' and parts['gill_l']['parent'] == parts['gill_r']['parent'] == 'head'
assert parts['arm_l']['parent'] == 'torso' and parts['orb']['parent'] == 'arm_l' and parts['tail']['parent'] == 'root'
rig = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("' + d['animation_files']['idle'] + '")' in rig and d['aqua_idle_field'] is True
assert 'if bool(settings.get("aqua_idle_field", false)):' in rig and '_aqua_idle_field.call("sample", state, elapsed)' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
field = (root / 'Scripts/Mutants/AquaIdleField.gd').read_text()
assert 'visible = animation_state == "idle"' in field and '6.0' in field
print('PASS: split Aqua idle, planted controls, scoped ripples and preserved clips (static only)')
