#!/usr/bin/env python3
"""Static-only contract; engine and visual review remain necessary."""
import json, subprocess
from pathlib import Path
from motion_files import load_motion
root = Path(__file__).resolve().parents[2]
path = 'Assets/Mutants/Mecha/Mecha_Motion.json'
d = load_motion(root / path)
old = json.loads(subprocess.check_output(['git', 'show', '777fecf:' + path], cwd=root))
for name, clip in old['animations'].items():
    if name not in ('attack_mecha', 'hurt'): assert d['animations'][name] == clip, name
for name in ('idle', 'flex'):
    raw = subprocess.check_output(['git', 'show', f'777fecf:Assets/Mutants/Mecha/Animations/{name}.json'], cwd=root)
    assert d['animations'][name] == json.loads(raw), name
for key, value in old.items():
    if key not in ('animations', 'animation_files'): assert d[key] == value, key
c = d['animations']['attack_mecha']
assert (c['frames'], c['fps'], c['travel_start'], c['impact'], c['release'], c['recover'], c['trail_start'], c['trail_end']) == (48, 24, 11, 22, 22, 29, 15, 26)
assert (c['gene'], c['delivery'], c['socket'], c['tip'], c['loop'], c['interpolation'], c['vfx_style']) == ('Mecha', 'melee', 'fist_r', [25, 25], False, 'linear', 'mecha_reactor_breaker')
assert [p['frame'] for p in c['poses']] == [0, 5, 10, 13, 18, 21, 22, 25, 29, 34, 40, 44, 48]
assert c['poses'][0]['bones'] == c['poses'][-1]['bones'] == {}
for pose in c['poses']:
    assert set(pose['bones']) <= {'head', 'arm_r', 'fist_r', 'gear_head', 'gear_shoulder'}
    assert all(abs(track['angle']) <= (18 if name.startswith('gear_') else 6) for name, track in pose['bones'].items())
parts = json.loads((root / 'Assets/Mutants/Mecha/Mecha_Rig.json').read_text())['parts']
assert parts['fist_r']['parent'] == 'arm_r' and parts['gear_head']['parent'] == 'head' and parts['gear_shoulder']['parent'] == 'shoulder_l'
rig = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("' + d['animation_files']['attack_mecha'] + '")' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
fx = (root / 'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'if _mecha and str(spec.get("vfx_style", "")) == "mecha_reactor_breaker" and frame >= float(spec["travel_start"]):' in fx
assert '_mecha_breaker_launch(home, seconds - float(spec["travel_start"]) / fps)' in fx
assert 'if _mecha and str(spec.get("vfx_style", "")) == "mecha_reactor_breaker":\n\t\t\t\t\t\t_mecha_breaker_impact(target, age)' in fx
assert 'vfx_style' not in d['animations']['attack']
move = (root / 'Scripts/Mutants/MoveChoreography.gd').read_text()
assert 'var destination: Vector2 = target - offset' in move and 'home.lerp(destination, advance * advance * advance).lerp(home, retreat)' in move
director = (root / 'Scripts/Mutants/AttackDirector.gd').read_text()
assert 'and not contact_sent:' in director and 'contact_sent = true' in director
print('PASS: split Reactor Breaker, scoped launch and impact, melee/single-contact contract (static only)')
