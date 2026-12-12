#!/usr/bin/env python3
"""Static-only guard; engine and visual review remain necessary."""
import json, subprocess
from pathlib import Path
from motion_files import load_motion
root = Path(__file__).resolve().parents[2]
path = 'Assets/Mutants/Aqua/Aqua_Motion.json'
d = load_motion(root / path)
old = json.loads(subprocess.check_output(['git', 'show', '38d950f:' + path], cwd=root))
for name, clip in old['animations'].items():
    if name not in ('flex', 'attack_aqua', 'hurt'): assert d['animations'][name] == clip, name
raw = subprocess.check_output(['git', 'show', '38d950f:Assets/Mutants/Aqua/Animations/idle.json'], cwd=root)
assert d['animations']['idle'] == json.loads(raw)
for key, value in old.items():
    if key not in ('animations', 'animation_files'): assert d[key] == value, key
c = d['animations']['flex']
assert (c['frames'], c['fps'], c['loop'], c['personality'], c['interpolation']) == (96, 24, False, True, 'linear')
assert [p['frame'] for p in c['poses']] == [0, 12, 24, 36, 48, 60, 72, 84, 96]
assert c['poses'][0]['bones'] == c['poses'][-1]['bones'] == {}
for pose in c['poses']:
    assert set(pose['bones']) <= {'head', 'arm_l', 'gill_l', 'gill_r', 'tail', 'orb'}
assert min(p['bones'].get('orb', {}).get('move', [0, 0])[1] for p in c['poses']) == -96
parts = json.loads((root / 'Assets/Mutants/Aqua/Aqua_Rig.json').read_text())['parts']
assert parts['orb']['parent'] == 'arm_l' and parts['gill_l']['parent'] == parts['gill_r']['parent'] == 'head'
rig = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("' + d['animation_files']['flex'] + '")' in rig
assert '(art["orb"] as Sprite2D).add_child(_aqua_flex_field)' in rig and '_aqua_flex_field.call("sample", state, elapsed)' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
field = (root / 'Scripts/Mutants/AquaFlexField.gd').read_text()
assert 'visible = animation_state == "flex"' in field and 'smoothstep(2.8, 3.7, elapsed)' in field
ambient = (root / 'Scripts/Mutants/AquaAmbient.gd').read_text()
assert 'if state == "defeat":\n\t\treturn' in ambient and 'var collapse:' not in ambient
print('PASS: split Aqua personality, orb-attached droplets, preserved clips and removed legacy defeat pool (static only)')
