#!/usr/bin/env python3
"""Offline structural tests only; not runtime or visual verification."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2]
path='Assets/Mutants/CrowReactor/CrowReactor_Motion.json'
cur=load_motion(root/path)
prior=json.loads(subprocess.check_output(['git','show','4fa6036:'+path],cwd=root))
for n,v in prior['animations'].items():
    if n not in ('flex_spark', 'attack_mecha', 'attack_umbra', 'attack_pyro', 'hurt'): assert cur['animations'][n]==v,n
for n in ('idle','flex'):
    old=json.loads(subprocess.check_output(['git','show','4fa6036:Assets/Mutants/CrowReactor/Animations/'+n+'.json'],cwd=root))
    assert cur['animations'][n]==old,n
for k,v in prior.items():
    if k not in ('animations','animation_files'): assert cur[k]==v,k
clip=cur['animations']['flex_spark'];flex=cur['animations']['flex']
assert (clip['frames'],clip['fps'],clip['loop'],clip['interpolation'],clip['personality'])==(192,24,False,'linear',True)
assert (flex['frames'],flex['fps'])==(192,24) and flex['variants']==['flex','flex_spark']
assert [p['frame'] for p in clip['poses']]==[0,13,24,36,48,64,76,92,104,112,125,144,163,176,192]
assert clip['poses'][0]['bones']==clip['poses'][-1]['bones']=={}
rig=json.loads((root/'Assets/Mutants/CrowReactor/CrowReactor_Rig.json').read_text())['parts']
for p in clip['poses']:
    assert set(p['bones'])<=set(rig)
    assert not set(p['bones']) & {'root','leg_l','leg_r'}
    assert all(abs(v.get('angle',0))<=15 for v in p['bones'].values())
uri=cur['animation_files']['flex_spark'];loader=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+uri+'")' in loader and 'personality_motion if state == "flex" else state' in loader
fx=(root/'Scripts/Mutants/CrowReactorFlex.gd').read_text()
assert 'if variant == "flex_spark":\n\t\t_draw_spark()\n\t\treturn' in fx
assert 'Spark-only rotating electrical halo' in fx and 'for arc_index in range(3)' in fx
assert 'SURFACE_MAPPER.map_point(Vector2(590, 225)' in fx
print('PASS: split spark personality, capsule preservation, mapped prop and scoped halo (static only)')
