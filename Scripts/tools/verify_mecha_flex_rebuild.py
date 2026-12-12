#!/usr/bin/env python3
"""Static-only contract; engine and visual review remain necessary."""
import json, subprocess
from pathlib import Path
from motion_files import load_motion
root = Path(__file__).resolve().parents[2]
path = 'Assets/Mutants/Mecha/Mecha_Motion.json'
d = load_motion(root / path)
old = json.loads(subprocess.check_output(['git', 'show', 'cffd19d:' + path], cwd=root))
for name, clip in old['animations'].items():
    if name not in ('flex', 'attack_mecha', 'hurt'): assert d['animations'][name] == clip, name
raw = subprocess.check_output(['git', 'show', 'cffd19d:Assets/Mutants/Mecha/Animations/idle.json'], cwd=root)
assert d['animations']['idle'] == json.loads(raw)
for key, value in old.items():
    if key not in ('animations', 'animation_files'): assert d[key] == value, key
c = d['animations']['flex']
assert (c['frames'], c['fps'], c['loop'], c['personality'], c['interpolation']) == (120, 24, False, True, 'linear')
assert [p['frame'] for p in c['poses']] == [0, 15, 30, 45, 60, 75, 90, 105, 120]
assert c['poses'][0]['bones'] == c['poses'][-1]['bones'] == {}
for pose in c['poses']:
    assert set(pose['bones']) <= {'head', 'arm_r', 'fist_r', 'gear_head', 'gear_shoulder'}
    assert all(abs(track['angle']) <= (12 if name.startswith('gear_') else 5) for name, track in pose['bones'].items())
parts = json.loads((root / 'Assets/Mutants/Mecha/Mecha_Rig.json').read_text())['parts']
assert parts['fist_r']['parent'] == 'arm_r' and parts['gear_head']['parent'] == 'head' and parts['gear_shoulder']['parent'] == 'shoulder_l'
rig = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("' + d['animation_files']['flex'] + '")' in rig
section = rig.split('if bool(settings.get("mecha_idle_field", false)):', 1)[1].split('if bool(settings.get("mecha_ambient", false))', 1)[0]
assert 'MechaFlexField.gd' in section and '_mecha_flex_field.call("setup", master_size)' in section
assert '_mecha_flex_field.call("sample", state, elapsed)' in rig and '(art["fist_r"] as Sprite2D).add_child(gear)' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
field = (root / 'Scripts/Mutants/MechaFlexField.gd').read_text()
assert 'visible = animation_state == "flex"' in field and 'smoothstep(3.4, 4.4, elapsed)' in field
systems = (root / 'Scripts/Mutants/MechaSystems.gd').read_text()
assert 'func _draw() -> void:\n\tif state == "defeat":\n\t\treturn' in systems
print('PASS: split Mecha personality, scoped halo, preserved clips and suppressed defeat sparks (static only)')
