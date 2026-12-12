#!/usr/bin/env python3
"""Static-only contract; engine and visual review remain necessary."""
import json, subprocess
from pathlib import Path
from motion_files import load_motion
root = Path(__file__).resolve().parents[2]
path = 'Assets/Mutants/Aether/Aether_Motion.json'
d = load_motion(root / path)
old = json.loads(subprocess.check_output(['git', 'show', 'd67a8d6:' + path], cwd=root))
for name, clip in old['animations'].items():
    if name not in ('attack_aether', 'hurt'): assert d['animations'][name] == clip, name
for name in ('idle', 'flex'):
    raw = subprocess.check_output(['git', 'show', f'd67a8d6:Assets/Mutants/Aether/Animations/{name}.json'], cwd=root)
    assert d['animations'][name] == json.loads(raw), name
for key, value in old.items():
    if key not in ('animations', 'animation_files'): assert d[key] == value, key
c = d['animations']['attack_aether']
assert (c['frames'], c['fps'], c['release'], c['impact'], c['sustain_end']) == (56, 24, 17, 28, 32)
assert (c['gene'], c['delivery'], c['socket'], c['tip'], c['loop'], c['interpolation'], c['vfx_style']) == ('Aether', 'ranged', 'torso', [50, -35], False, 'linear', 'aether_celestial_gale')
assert [p['frame'] for p in c['poses']] == [0, 6, 12, 16, 17, 21, 25, 28, 32, 40, 48, 52, 56]
assert c['poses'][0]['bones'] == c['poses'][-1]['bones'] == {}
for pose in c['poses']:
    assert set(pose['bones']) <= {'head', 'hair', 'scarf', 'arm_l', 'arm_r', 'tail'}
    assert all(abs(track['angle']) <= 6 for track in pose['bones'].values())
parts = json.loads((root / 'Assets/Mutants/Aether/Aether_Rig.json').read_text())['parts']
assert parts['hair']['parent'] == 'head' and parts['scarf']['parent'] == 'torso' and parts['arm_l']['parent'] == parts['arm_r']['parent'] == 'torso'
rig = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("' + d['animation_files']['attack_aether'] + '")' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
fx = (root / 'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'if _aether and str(spec.get("vfx_style", "")) == "aether_celestial_gale" and seconds >= release:' in fx
assert '_aether_gale_floor(context["feet"], seconds - release)' in fx
assert 'if str(spec.get("vfx_style", "")) == "aether_celestial_gale":\n\t\t\t\t\t_aether_gale_stars(muzzle.lerp(target, reach), direction, fade)' in fx
assert 'vfx_style' not in d['animations']['attack']
assert '"feet": to_local(actor.global_position)' in (root / 'Scripts/Mutants/AttackVFX.gd').read_text()
move = (root / 'Scripts/Mutants/MoveChoreography.gd').read_text()
assert 'if delivery not in ["melee", "leap"]:\n\t\treturn home' in move
director = (root / 'Scripts/Mutants/AttackDirector.gd').read_text()
assert 'and not contact_sent:' in director and 'contact_sent = true' in director
print('PASS: split Celestial Gale, scoped stars, preserved fallback and ranged contact contract (static only)')
