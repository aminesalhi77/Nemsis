#!/usr/bin/env python3
"""Static-only guard; runtime and visuals require PC review."""
import json, subprocess
from pathlib import Path
from motion_files import load_motion
root = Path(__file__).resolve().parents[2]
path = 'Assets/Mutants/Umbra/Umbra_Motion.json'
d = load_motion(root / path)
old = json.loads(subprocess.check_output(['git', 'show', 'b260541:' + path], cwd=root))
for name, clip in old['animations'].items():
    if name not in ('idle', 'flex', 'attack_umbra', 'hurt'): assert d['animations'][name] == clip, name
for key, value in old.items():
    if key != 'animations': assert d[key] == value, key
c = d['animations']['idle']
assert (c['frames'], c['fps'], c['loop'], c['interpolation']) == (168, 24, True, 'linear')
assert [p['frame'] for p in c['poses']] == list(range(0, 169, 14))
assert c['poses'][0]['bones'] == c['poses'][-1]['bones']
for pose in c['poses']:
    assert set(pose['bones']) == {'head', 'arm_l', 'arm_r', 'cape', 'tail'}
    assert all(abs(track['angle']) <= 1.8 for track in pose['bones'].values())
parts = json.loads((root / 'Assets/Mutants/Umbra/Umbra_Rig.json').read_text())['parts']
assert parts['head']['parent'] == 'torso' and parts['cape']['parent'] == 'torso'
assert parts['arm_l']['parent'] == 'shoulder_l' and parts['arm_r']['parent'] == 'shoulder_r'
assert parts['fist_l']['parent'] == 'arm_l' and parts['fist_r']['parent'] == 'arm_r' and parts['tail']['parent'] == 'root'
rig = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("' + d['animation_files']['idle'] + '")' in rig and d['umbra_idle_field'] is True
assert 'if bool(settings.get("umbra_idle_field", false)):' in rig and '_umbra_idle_field.call("sample", state, elapsed)' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
field = (root / 'Scripts/Mutants/UmbraIdleField.gd').read_text()
assert 'visible = animation_state == "idle"' in field and '7.0' in field
print('PASS: split Umbra idle, planted controls, scoped shadow halo and preserved clips (static only)')
