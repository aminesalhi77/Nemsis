#!/usr/bin/env python3
"""Static-only contract; engine and visual review remain necessary."""
import json, subprocess
from pathlib import Path
from motion_files import load_motion
root = Path(__file__).resolve().parents[2]
path = 'Assets/Mutants/Terra/Terra_Motion.json'
d = load_motion(root / path)
old = json.loads(subprocess.check_output(['git', 'show', '029756c:' + path], cwd=root))
for name, clip in old['animations'].items():
    if name not in ('flex', 'attack_terra', 'hurt'): assert d['animations'][name] == clip, name
raw = subprocess.check_output(['git', 'show', '029756c:Assets/Mutants/Terra/Animations/idle.json'], cwd=root)
assert d['animations']['idle'] == json.loads(raw)
for key, value in old.items():
    if key not in ('animations', 'animation_files'): assert d[key] == value, key
c = d['animations']['flex']
assert (c['frames'], c['fps'], c['loop'], c['personality'], c['interpolation']) == (96, 24, False, True, 'linear')
assert [p['frame'] for p in c['poses']] == [0, 12, 24, 36, 48, 60, 72, 84, 96]
assert c['poses'][0]['bones'] == c['poses'][-1]['bones'] == {}
for pose in c['poses']:
    assert set(pose['bones']) <= {'head', 'arm_r', 'fist_r', 'tail'}
    assert all(abs(track['angle']) <= 5 for track in pose['bones'].values())
parts = json.loads((root / 'Assets/Mutants/Terra/Terra_Rig.json').read_text())['parts']
assert parts['fist_r']['parent'] == 'arm_r' and parts['arm_r']['parent'] == 'shoulder_r' and parts['head']['parent'] == 'torso'
rig = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("' + d['animation_files']['flex'] + '")' in rig
section = rig.split('if bool(settings.get("terra_idle_field", false)):', 1)[1].split('if bool(settings.get("terra_ambient", false)):', 1)[0]
assert 'TerraFlexField.gd' in section and '_terra_flex_field.call("setup", master_size)' in section
assert '_terra_flex_field.call("sample", state, elapsed)' in rig
assert '(art["fist_r"] as Sprite2D).add_child(_terra_pebble)' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
field = (root / 'Scripts/Mutants/TerraFlexField.gd').read_text()
assert 'visible = animation_state == "flex"' in field and 'smoothstep(2.8, 3.65, elapsed)' in field
ambient = (root / 'Scripts/Mutants/TerraAmbient.gd').read_text()
assert 'elif state == "defeat":' not in ambient and 'elif state != "idle":\n\t\tintensity = 0.0' in ambient
print('PASS: split Terra personality, scoped halo, preserved clips and removed legacy defeat dust (static only)')
