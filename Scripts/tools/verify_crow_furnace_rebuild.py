#!/usr/bin/env python3
"""Offline structural checks; no runtime or visual approval."""
import json, subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2]
path='Assets/Mutants/CrowReactor/CrowReactor_Motion.json'
cur=load_motion(root/path)
old=json.loads(subprocess.check_output(['git','show','3418cab:'+path],cwd=root))
for n,v in old['animations'].items():
    if n not in ('attack_pyro', 'hurt'): assert cur['animations'][n]==v,n
for n in ('idle','flex','flex_spark','attack_mecha','attack_umbra'):
    raw=subprocess.check_output(['git','show',f'3418cab:Assets/Mutants/CrowReactor/Animations/{n}.json'],cwd=root)
    assert cur['animations'][n]==json.loads(raw),n
for k,v in old.items():
    if k not in ('animations','animation_files'): assert cur[k]==v,k
c=cur['animations']['attack_pyro']
assert (c['frames'],c['fps'],c['release'],c['impact'],c['sustain_end'])==(108,24,30,48,64)
assert (c['gene'],c['delivery'],c['socket'],c['tip'],c['loop'],c['interpolation'])==('Pyro','ranged','claws_r',[0,-12],False,'linear')
assert [p['frame'] for p in c['poses']]==[0,8,16,24,29,30,35,42,48,56,64,71,80,90,100,108]
assert c['poses'][0]['bones']==c['poses'][-1]['bones']=={}
parts=json.loads((root/'Assets/Mutants/CrowReactor/CrowReactor_Rig.json').read_text())['parts']
for p in c['poses']:
    assert set(p['bones'])<=set(parts) and not set(p['bones']) & {'root','leg_l','leg_r'}
    assert all(abs(v['angle'])<=14 for v in p['bones'].values())
rig=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+cur['animation_files']['attack_pyro']+'")' in rig
fx=(root/'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'str(context["identity"]) == "CrowReactor" and str(spec["gene"]) == "Pyro"' in fx
assert 'if _crow_pyro and seconds >= release:\n\t\t_crow_furnace_floor(context["feet"], seconds - release)' in fx
assert '_crow_furnace_plume(' in fx and '_crow_furnace_impact(target, direction, age)' in fx
assert '"feet": to_local(actor.global_position)' in (root/'Scripts/Mutants/AttackVFX.gd').read_text()
assert 'if delivery not in ["melee", "leap"]:\n\t\treturn home' in (root/'Scripts/Mutants/MoveChoreography.gd').read_text()
director=(root/'Scripts/Mutants/AttackDirector.gd').read_text()
assert 'and not contact_sent:' in director and 'contact_sent = true' in director
print('PASS: split furnace, attacker-anchored arena ring, preserved clips and single-contact contract (static only)')
