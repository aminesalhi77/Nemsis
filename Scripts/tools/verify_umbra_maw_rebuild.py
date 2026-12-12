#!/usr/bin/env python3
"""Static-only contract; engine and visual review remain necessary."""
import json, subprocess
from pathlib import Path
from motion_files import load_motion
root = Path(__file__).resolve().parents[2]
path = 'Assets/Mutants/Umbra/Umbra_Motion.json'
d = load_motion(root / path)
old = json.loads(subprocess.check_output(['git', 'show', 'b5ece8e:' + path], cwd=root))
for name, clip in old['animations'].items():
    if name not in ('attack_umbra', 'hurt'): assert d['animations'][name] == clip, name
for name in ('idle', 'flex'):
    raw = subprocess.check_output(['git', 'show', f'b5ece8e:Assets/Mutants/Umbra/Animations/{name}.json'], cwd=root)
    assert d['animations'][name] == json.loads(raw), name
for key, value in old.items():
    if key not in ('animations', 'animation_files'): assert d[key] == value, key
c = d['animations']['attack_umbra']
assert (c['frames'], c['fps'], c['release'], c['impact'], c['sustain_end']) == (56, 24, 17, 28, 33)
assert (c['gene'], c['delivery'], c['socket'], c['tip'], c['loop'], c['interpolation'], c['vfx_style']) == ('Umbra', 'ranged', 'torso', [55, -100], False, 'linear', 'umbra_abyssal_maw')
assert [p['frame'] for p in c['poses']] == [0, 6, 12, 16, 17, 21, 25, 28, 33, 40, 48, 52, 56]
assert c['poses'][0]['bones'] == c['poses'][-1]['bones'] == {}
for pose in c['poses']:
    assert set(pose['bones']) <= {'head', 'arm_l', 'arm_r', 'cape', 'tail'}
    assert all(abs(track['angle']) <= 6 for track in pose['bones'].values())
parts = json.loads((root / 'Assets/Mutants/Umbra/Umbra_Rig.json').read_text())['parts']
assert parts['cape']['parent'] == 'torso' and parts['arm_l']['parent'] == 'shoulder_l' and parts['arm_r']['parent'] == 'shoulder_r'
rig = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("' + d['animation_files']['attack_umbra'] + '")' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
fx = (root / 'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'if _umbra and str(spec.get("vfx_style", "")) == "umbra_abyssal_maw" and seconds >= release:' in fx
assert '_umbra_maw_floor(context["feet"], seconds - release)' in fx
assert 'if str(spec.get("vfx_style", "")) == "umbra_abyssal_maw":\n\t\t\t\t\t_umbra_maw_front(muzzle.lerp(target, reach), direction, fade)' in fx
assert 'vfx_style' not in d['animations']['attack']
assert '"feet": to_local(actor.global_position)' in (root / 'Scripts/Mutants/AttackVFX.gd').read_text()
move = (root / 'Scripts/Mutants/MoveChoreography.gd').read_text()
assert 'if delivery not in ["melee", "leap"]:\n\t\treturn home' in move
director = (root / 'Scripts/Mutants/AttackDirector.gd').read_text()
assert 'and not contact_sent:' in director and 'contact_sent = true' in director
print('PASS: split Abyssal Maw, scoped arcs, preserved fallback and ranged contact contract (static only)')
