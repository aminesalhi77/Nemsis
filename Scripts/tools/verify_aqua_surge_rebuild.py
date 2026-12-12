#!/usr/bin/env python3
"""Static-only contract; engine and visual review remain necessary."""
import json, subprocess
from pathlib import Path
from motion_files import load_motion
root = Path(__file__).resolve().parents[2]
path = 'Assets/Mutants/Aqua/Aqua_Motion.json'
d = load_motion(root / path)
old = json.loads(subprocess.check_output(['git', 'show', '7adaf53:' + path], cwd=root))
for name, clip in old['animations'].items():
    if name not in ('attack_aqua', 'hurt'): assert d['animations'][name] == clip, name
for name in ('idle', 'flex'):
    raw = subprocess.check_output(['git', 'show', f'7adaf53:Assets/Mutants/Aqua/Animations/{name}.json'], cwd=root)
    assert d['animations'][name] == json.loads(raw), name
for key, value in old.items():
    if key not in ('animations', 'animation_files'): assert d[key] == value, key
c = d['animations']['attack_aqua']
assert (c['frames'], c['fps'], c['release'], c['impact'], c['sustain_end']) == (48, 24, 16, 25, 30)
assert (c['gene'], c['delivery'], c['socket'], c['tip'], c['loop'], c['interpolation'], c['vfx_style']) == ('Aqua', 'ranged', 'orb', [0, 0], False, 'linear', 'aqua_tidal_surge')
assert [p['frame'] for p in c['poses']] == [0, 5, 10, 15, 16, 19, 22, 25, 30, 35, 41, 45, 48]
assert c['poses'][0]['bones'] == c['poses'][-1]['bones'] == {}
for pose in c['poses']:
    assert set(pose['bones']) <= {'head', 'arm_l', 'gill_l', 'gill_r', 'tail', 'orb'}
    assert all(abs(track['angle']) <= 6 for track in pose['bones'].values())
parts = json.loads((root / 'Assets/Mutants/Aqua/Aqua_Rig.json').read_text())['parts']
assert parts['orb']['parent'] == 'arm_l' and parts['arm_l']['parent'] == 'torso'
assert parts['gill_l']['parent'] == parts['gill_r']['parent'] == 'head'
rig = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("' + d['animation_files']['attack_aqua'] + '")' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
fx = (root / 'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'if str(context["identity"]) == "Aqua" and str(spec.get("vfx_style", "")) == "aqua_tidal_surge" and seconds >= release:' in fx
assert '_aqua_tidal_floor(context["feet"], seconds - release)' in fx
assert 'if str(context["identity"]) == "Aqua" and str(spec.get("vfx_style", "")) == "aqua_tidal_surge":\n\t\t\t\t\t_aqua_tidal_crest(muzzle.lerp(target, reach), direction, fade)' in fx
assert 'vfx_style' not in d['animations']['attack']
assert '"feet": to_local(actor.global_position)' in (root / 'Scripts/Mutants/AttackVFX.gd').read_text()
move = (root / 'Scripts/Mutants/MoveChoreography.gd').read_text()
assert 'if delivery not in ["melee", "leap"]:\n\t\treturn home' in move
director = (root / 'Scripts/Mutants/AttackDirector.gd').read_text()
assert 'and not contact_sent:' in director and 'contact_sent = true' in director
print('PASS: split Tidal Surge, scoped crest, preserved fallback and ranged contact contract (static only)')
