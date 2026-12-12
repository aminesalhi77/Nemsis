#!/usr/bin/env python3
"""Static checks only; engine behavior and visuals require PC review."""
import json, subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2];path='Assets/Mutants/DreadCavalier/DreadCavalier_Motion.json'
d=load_motion(root/path);old=json.loads(subprocess.check_output(['git','show','df9c66d:'+path],cwd=root))
for n,v in old['animations'].items():
    if n not in ('attack_pyro','hurt'): assert d['animations'][n]==v,n
for n in ('idle','flex','attack_umbra','attack_terra','attack_aether'):
    raw=subprocess.check_output(['git','show',f'df9c66d:Assets/Mutants/DreadCavalier/Animations/{n}.json'],cwd=root)
    assert d['animations'][n]==json.loads(raw),n
for k,v in old.items():
    if k not in ('animations','animation_files'): assert d[k]==v,k
c=d['animations']['attack_pyro'];assert (c['frames'],c['fps'],c['release'],c['impact'],c['sustain_end'])==(60,24,18,30,34)
assert (c['gene'],c['delivery'],c['socket'],c['tip'],c['loop'],c['interpolation'])==('Pyro','ranged','scythe',[-230,-180],False,'linear')
assert [p['frame'] for p in c['poses']]==[0,6,12,17,18,22,27,30,34,40,48,54,60]
assert c['poses'][0]['bones']==c['poses'][-1]['bones']=={}
allowed={'rider_arm_l','horse_neck','horse_head','rider_head','tail','cloak','mane'}
for p in c['poses']:
    assert set(p['bones'])<=allowed and all(abs(v['angle'])<=7 for v in p['bones'].values())
parts=json.loads((root/'Assets/Mutants/DreadCavalier/DreadCavalier_Rig.json').read_text())['parts']
assert parts['scythe']['parent']=='rider_hand_l' and parts['rider_hand_l']['parent']=='rider_arm_l'
rig=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+d['animation_files']['attack_pyro']+'")' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
fx=(root/'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'if _cavalier and str(spec["gene"]) == "Pyro" and seconds >= release:' in fx
assert '_cavalier_hellfire_floor(context["feet"], seconds - release)' in fx
assert '_cavalier_hellfire_sparks(muzzle.lerp(target, reach), direction, fade)' in fx
assert '"feet": to_local(actor.global_position)' in (root/'Scripts/Mutants/AttackVFX.gd').read_text()
move=(root/'Scripts/Mutants/MoveChoreography.gd').read_text()
assert 'if delivery not in ["melee", "leap"]:\n\t\treturn home' in move
director=(root/'Scripts/Mutants/AttackDirector.gd').read_text()
assert 'and not contact_sent:' in director and 'contact_sent = true' in director
print('PASS: split Pyro ranged attack, scoped embers, preserved clips and contact contract (static only)')
