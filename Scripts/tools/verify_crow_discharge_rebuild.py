#!/usr/bin/env python3
"""Static contract and scoped-regression checks; not visual/runtime tests."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2]
path='Assets/Mutants/CrowReactor/CrowReactor_Motion.json'
cur=load_motion(root/path)
old=json.loads(subprocess.check_output(['git','show','36431fa:'+path],cwd=root))
for n,v in old['animations'].items():
    if n not in ('attack_mecha', 'attack_umbra', 'attack_pyro', 'hurt'): assert cur['animations'][n]==v,n
for n in ('idle','flex','flex_spark'):
    data=subprocess.check_output(['git','show',f'36431fa:Assets/Mutants/CrowReactor/Animations/{n}.json'],cwd=root)
    assert cur['animations'][n]==json.loads(data),n
for k,v in old.items():
    if k not in ('animations','animation_files'): assert cur[k]==v,k
clip=cur['animations']['attack_mecha']
assert (clip['frames'],clip['fps'],clip['release'],clip['impact'],clip['sustain_end'])==(96,24,28,44,58)
assert (clip['gene'],clip['delivery'],clip['socket'],clip['tip'])==('Mecha','ranged','claws_r',[0,-12])
assert not clip['loop'] and clip['interpolation']=='linear'
assert [p['frame'] for p in clip['poses']]==[0,6,14,22,27,28,32,38,44,51,58,66,76,86,96]
assert clip['poses'][0]['bones']==clip['poses'][-1]['bones']=={}
parts=json.loads((root/'Assets/Mutants/CrowReactor/CrowReactor_Rig.json').read_text())['parts']
for p in clip['poses']:
    assert set(p['bones'])<=set(parts) and not set(p['bones']) & {'root','leg_l','leg_r'}
    assert all(abs(v['angle'])<=15 for v in p['bones'].values())
assert 'preload("'+cur['animation_files']['attack_mecha']+'")' in (root/'Scripts/Mutants/MutantRig.gd').read_text()
composer=(root/'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'str(context["identity"]) == "CrowReactor" and str(spec["gene"]) == "Mecha"' in composer
assert '_crow_impact(target, direction, age)' in composer
section=composer.split('func _crow_impact(',1)[1].split('func _crow_shadow_charge(',1)[0]
assert 'Expanding ion arcs' in section and 'torso-height aim point' in section
move=(root/'Scripts/Mutants/MoveChoreography.gd').read_text()
assert 'if delivery not in ["melee", "leap"]:\n\t\treturn home' in move
director=(root/'Scripts/Mutants/AttackDirector.gd').read_text()
assert 'and not contact_sent:' in director and 'contact_sent = true' in director
print('PASS: split ranged discharge, single-contact contract, scoped arcs and preserved clips (static only)')
