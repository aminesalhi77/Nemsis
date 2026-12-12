#!/usr/bin/env python3
"""Static-only contract; runtime and visual review remain necessary."""
import json, subprocess
from pathlib import Path
from motion_files import load_motion
root = Path(__file__).resolve().parents[2]
path = 'Assets/Mutants/Aether/Aether_Motion.json'
d = load_motion(root / path)
old = json.loads(subprocess.check_output(['git', 'show', 'bf8c787:' + path], cwd=root))
for name, clip in old['animations'].items():
    if name != 'hurt': assert d['animations'][name] == clip, name
for name in ('idle', 'flex', 'attack_aether'):
    raw = subprocess.check_output(['git', 'show', f'bf8c787:Assets/Mutants/Aether/Animations/{name}.json'], cwd=root)
    assert d['animations'][name] == json.loads(raw), name
for key, value in old.items():
    if key not in ('animations', 'animation_files'): assert d[key] == value, key
c = d['animations']['hurt']
assert (c['frames'], c['fps'], c['loop']) == (22, 24, False)
assert [p['frame'] for p in c['poses']] == [0, 2, 4, 7, 10, 14, 18, 20, 22]
assert c['poses'][0]['bones'] == c['poses'][-1]['bones'] == {}
for pose in c['poses']:
    assert set(pose['bones']) <= {'head', 'hair', 'scarf', 'arm_l', 'arm_r', 'tail'}
    assert all(abs(track['angle']) <= 5 for track in pose['bones'].values())
parts = json.loads((root / 'Assets/Mutants/Aether/Aether_Rig.json').read_text())['parts']
assert parts['hair']['parent'] == 'head' and parts['scarf']['parent'] == 'torso'
assert parts['arm_l']['parent'] == parts['arm_r']['parent'] == 'torso' and parts['tail']['parent'] == 'root'
rig = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("' + d['animation_files']['hurt'] + '")' in rig
section = rig.split('if bool(settings.get("aether_idle_field", false)):', 1)[1].split('if bool(settings.get("aether_ambient", false)):', 1)[0]
assert 'AetherHurtField.gd' in section and '_aether_hurt_field.call("setup", master_size)' in section
assert '_aether_hurt_field.call("sample", state, elapsed)' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
field = (root / 'Scripts/Mutants/AetherHurtField.gd').read_text()
assert 'visible = animation_state == "hurt"' in field and '1.0 - smoothstep(.05, .7, elapsed)' in field
print('PASS: split Aether hurt, scoped starlight ripple, preserved clips and shared ash timeline (static only)')
