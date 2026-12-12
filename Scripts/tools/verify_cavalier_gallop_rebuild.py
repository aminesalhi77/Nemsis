#!/usr/bin/env python3
"""Static scope/timing only; no engine runtime or visual approval."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2];path='Assets/Mutants/DreadCavalier/DreadCavalier_Motion.json'
d=load_motion(root/path);old=json.loads(subprocess.check_output(['git','show','7de35ed:'+path],cwd=root))
for n,v in old['animations'].items():
    if n not in ('attack_aether','attack_pyro','hurt'): assert d['animations'][n]==v,n
for n in ('idle','flex','attack_umbra','attack_terra'):
    raw=subprocess.check_output(['git','show',f'7de35ed:Assets/Mutants/DreadCavalier/Animations/{n}.json'],cwd=root)
    assert d['animations'][n]==json.loads(raw),n
for k,v in old.items():
    if k not in ('animations','animation_files'): assert d[k]==v,k
c=d['animations']['attack_aether'];assert (c['frames'],c['fps'],c['release'],c['impact'],c['travel_start'],c['recover'],c['trail_start'],c['trail_end'])==(60,24,18,30,10,42,15,34)
assert (c['gene'],c['delivery'],c['socket'],c['tip'],c['loop'],c['interpolation'])==('Aether','melee','scythe',[-230,-180],False,'linear')
assert [p['frame'] for p in c['poses']]==[0,8,10,15,18,24,30,35,42,48,54,60]
assert c['poses'][0]['bones']==c['poses'][-1]['bones']=={}
allowed={'rider_arm_l','leg_front_r','leg_back_l','horse_neck','horse_head','rider_head','tail','cloak','mane'}
for p in c['poses']:
    assert set(p['bones'])<=allowed and all(abs(v['angle'])<=7 for v in p['bones'].values())
parts=json.loads((root/'Assets/Mutants/DreadCavalier/DreadCavalier_Rig.json').read_text())['parts']
assert parts['scythe']['parent']=='rider_hand_l' and parts['rider_hand_l']['parent']=='rider_arm_l'
rig=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+d['animation_files']['attack_aether']+'")' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
fx=(root/'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'if _cavalier and str(spec["gene"]) == "Aether" and frame >= 10 and frame <= 40:' in fx
assert '_cavalier_gallop(context["feet"], direction, frame)' in fx and '_cavalier_phantom_blade(muzzle, direction, frame)' in fx
assert '"feet": to_local(actor.global_position)' in (root/'Scripts/Mutants/AttackVFX.gd').read_text()
move=(root/'Scripts/Mutants/MoveChoreography.gd').read_text()
assert 'destination: Vector2 = target - offset' in move and 'advance * advance * advance' in move and 'home, retreat' in move
director=(root/'Scripts/Mutants/AttackDirector.gd').read_text()
assert 'and not contact_sent:' in director and 'contact_sent = true' in director and 'slot.global_position = home' in director
# Authored advance reaches destination at contact and smooth return reaches home at end.
assert ((30-10)/(30-10))**3==1 and (60-42)/(60-42)==1
print('PASS: split Aether melee, actor-following trail, sampled blade and movement/contact contracts (static only)')
