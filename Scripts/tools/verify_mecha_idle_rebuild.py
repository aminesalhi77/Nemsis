#!/usr/bin/env python3
"""Static-only guard; runtime and visuals require PC review."""
import json, subprocess
from pathlib import Path
from motion_files import load_motion
root = Path(__file__).resolve().parents[2]
path = 'Assets/Mutants/Mecha/Mecha_Motion.json'
d = load_motion(root / path)
old = json.loads(subprocess.check_output(['git', 'show', '3274727:' + path], cwd=root))
for name, clip in old['animations'].items():
    if name not in ('idle', 'flex', 'attack_mecha', 'hurt'): assert d['animations'][name] == clip, name
for key, value in old.items():
    if key != 'animations': assert d[key] == value, key
c = d['animations']['idle']
assert (c['frames'], c['fps'], c['loop'], c['interpolation']) == (144, 24, True, 'linear')
assert [p['frame'] for p in c['poses']] == list(range(0, 145, 12))
assert c['poses'][0]['bones'] == c['poses'][-1]['bones']
for pose in c['poses']:
    assert set(pose['bones']) == {'head', 'arm_l', 'arm_r', 'gear_head', 'gear_shoulder'}
    assert all(abs(track['angle']) <= (10 if name.startswith('gear_') else 1.8) for name, track in pose['bones'].items())
parts = json.loads((root / 'Assets/Mutants/Mecha/Mecha_Rig.json').read_text())['parts']
assert parts['gear_head']['parent'] == 'head' and parts['gear_shoulder']['parent'] == 'shoulder_l'
assert parts['fist_l']['parent'] == 'arm_l' and parts['fist_r']['parent'] == 'arm_r'
rig = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("' + d['animation_files']['idle'] + '")' in rig and d['mecha_idle_field'] is True
assert 'if bool(settings.get("mecha_idle_field", false)):' in rig and '_mecha_idle_field.call("sample", state, elapsed)' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
field = (root / 'Scripts/Mutants/MechaIdleField.gd').read_text()
assert 'visible = animation_state == "idle"' in field and '6.0' in field
print('PASS: split Mecha idle, planted controls, scoped diagnostic ring and preserved clips (static only)')
