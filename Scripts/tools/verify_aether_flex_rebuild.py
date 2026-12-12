#!/usr/bin/env python3
"""Static-only contract; engine and visual review remain necessary."""
import json, subprocess
from pathlib import Path
from motion_files import load_motion
root = Path(__file__).resolve().parents[2]
path = 'Assets/Mutants/Aether/Aether_Motion.json'
d = load_motion(root / path)
old = json.loads(subprocess.check_output(['git', 'show', '690973e:' + path], cwd=root))
for name, clip in old['animations'].items():
    if name not in ('flex', 'attack_aether', 'hurt'): assert d['animations'][name] == clip, name
raw = subprocess.check_output(['git', 'show', '690973e:Assets/Mutants/Aether/Animations/idle.json'], cwd=root)
assert d['animations']['idle'] == json.loads(raw)
for key, value in old.items():
    if key not in ('animations', 'animation_files'): assert d[key] == value, key
c = d['animations']['flex']
assert (c['frames'], c['fps'], c['loop'], c['personality'], c['interpolation']) == (120, 24, False, True, 'linear')
assert [p['frame'] for p in c['poses']] == [0, 15, 30, 45, 60, 75, 90, 105, 120]
assert c['poses'][0]['bones'] == c['poses'][-1]['bones'] == {}
for pose in c['poses']:
    assert set(pose['bones']) <= {'head', 'hair', 'scarf', 'arm_l', 'arm_r', 'tail'}
    assert all(abs(track['angle']) <= 6 for track in pose['bones'].values())
parts = json.loads((root / 'Assets/Mutants/Aether/Aether_Rig.json').read_text())['parts']
assert parts['hair']['parent'] == 'head' and parts['scarf']['parent'] == 'torso' and parts['arm_l']['parent'] == parts['arm_r']['parent'] == 'torso'
rig = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("' + d['animation_files']['flex'] + '")' in rig
section = rig.split('if bool(settings.get("aether_idle_field", false)):', 1)[1].split('if bool(settings.get("aether_ambient", false)):', 1)[0]
assert 'AetherFlexField.gd' in section and '_aether_flex_field.call("setup", master_size)' in section
assert '_aether_flex_field.call("sample", state, elapsed)' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
field = (root / 'Scripts/Mutants/AetherFlexField.gd').read_text()
assert 'visible = animation_state == "flex"' in field and 'smoothstep(3.5, 4.5, elapsed)' in field
wisps = (root / 'Scripts/Mutants/AetherWisps.gd').read_text()
assert 'func _draw() -> void:\n\tif state == "defeat":\n\t\treturn' in wisps and '_draw_personality_wisp()' in wisps
print('PASS: split Aether personality, scoped halo, preserved clips and suppressed defeat wisps (static only)')
