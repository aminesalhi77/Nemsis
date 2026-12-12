#!/usr/bin/env python3
"""Offline contracts only; does not verify runtime, motion or visuals."""
import json, subprocess
from pathlib import Path
from motion_files import load_motion
root = Path(__file__).resolve().parents[2]
path = 'Assets/Mutants/CrowReactor/CrowReactor_Motion.json'
cur = load_motion(root / path)
old = json.loads(subprocess.check_output(['git', 'show', '3bdf5f2:' + path], cwd=root))
for n, v in old['animations'].items():
    if n not in ('attack_umbra', 'attack_pyro', 'hurt'): assert cur['animations'][n] == v, n
for n in ('idle', 'flex', 'flex_spark', 'attack_mecha'):
    raw = subprocess.check_output(['git', 'show', f'3bdf5f2:Assets/Mutants/CrowReactor/Animations/{n}.json'], cwd=root)
    assert cur['animations'][n] == json.loads(raw), n
for k, v in old.items():
    if k not in ('animations', 'animation_files'): assert cur[k] == v, k
c = cur['animations']['attack_umbra']
assert (c['frames'],c['fps'],c['release'],c['impact'],c['sustain_end']) == (96,24,29,48,50)
assert (c['gene'],c['delivery'],c['socket'],c['tip'],c['loop'],c['interpolation']) == ('Umbra','ranged','claws_r',[0,-12],False,'linear')
assert [p['frame'] for p in c['poses']] == [0,8,16,24,28,29,34,42,48,50,58,66,76,86,96]
assert c['poses'][0]['bones'] == c['poses'][-1]['bones'] == {}
parts = json.loads((root/'Assets/Mutants/CrowReactor/CrowReactor_Rig.json').read_text())['parts']
for p in c['poses']:
    assert set(p['bones']) <= set(parts) and not set(p['bones']) & {'root','leg_l','leg_r'}
    assert all(abs(v['angle']) <= 14 for v in p['bones'].values())
rig = (root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+cur['animation_files']['attack_umbra']+'")' in rig
fx = (root/'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'str(context["identity"]) == "CrowReactor" and str(spec["gene"]) == "Umbra"' in fx
assert '_crow_shadow_flock(' in fx and '_crow_shadow_impact(target, direction, age)' in fx
section = fx.split('func _crow_shadow_impact(',1)[1].split('func _crow_furnace_charge(',1)[0]
assert 'Shadow-feather fragments' in section and 'for i in range(12)' in section
move = (root/'Scripts/Mutants/MoveChoreography.gd').read_text()
assert 'if delivery not in ["melee", "leap"]:\n\t\treturn home' in move
director = (root/'Scripts/Mutants/AttackDirector.gd').read_text()
assert 'and not contact_sent:' in director and 'contact_sent = true' in director
print('PASS: split Umbra flock, scoped fragments, timing and preserved clips (static only)')
