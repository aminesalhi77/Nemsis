#!/usr/bin/env python3
"""Offline source/data guard, not a Godot execution or visual proof."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2]
path='Assets/Mutants/CrowReactor/CrowReactor_Motion.json'
cur=load_motion(root/path)
prior=json.loads(subprocess.check_output(['git','show','5b56f59:'+path],cwd=root))
for n,v in prior['animations'].items():
    if n not in ('flex', 'flex_spark', 'attack_mecha', 'attack_umbra', 'attack_pyro', 'hurt'): assert cur['animations'][n]==v,n
old_idle=json.loads(subprocess.check_output(['git','show','5b56f59:Assets/Mutants/CrowReactor/Animations/idle.json'],cwd=root))
assert cur['animations']['idle']==old_idle
for k,v in prior.items():
    if k not in ('animations','animation_files'): assert cur[k]==v,k
clip=cur['animations']['flex'];spark=cur['animations']['flex_spark']
assert (clip['frames'],clip['fps'],clip['loop'],clip['interpolation'],clip['personality'])==(192,24,False,'linear',True)
assert clip['variants']==['flex','flex_spark'] and (spark['frames'],spark['fps'])==(192,24)
assert [p['frame'] for p in clip['poses']]==[0,12,24,40,41,56,67,72,88,104,116,128,142,155,168,180,192]
assert clip['poses'][0]['bones']==clip['poses'][-1]['bones']=={}
parts=json.loads((root/'Assets/Mutants/CrowReactor/CrowReactor_Rig.json').read_text())['parts']
for p in clip['poses']:
    assert set(p['bones'])<=set(parts)
    assert not set(p['bones']) & {'root','leg_l','leg_r'}
    assert all(abs(ch.get('angle',0))<=18 and ch.get('move',[0,0])==[0,0] for ch in p['bones'].values())
assert max(abs(p['bones'].get('forearm_r',{}).get('angle',0)) for p in clip['poses'])>=12
uri=cur['animation_files']['flex'];rig=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+uri+'")' in rig and 'personality_motion if state == "flex" else state' in rig
fx=(root/'Scripts/Mutants/CrowReactorFlex.gd').read_text()
assert 'if variant == "flex_spark":\n\t\t_draw_spark()\n\t\treturn' in fx
assert 'var launch_age: float = elapsed - 0.55' in fx and 'var return_age: float = elapsed - 6.45' in fx
assert 'SURFACE_MAPPER.map_point(Vector2(340, 95)' in fx and 'SURFACE_MAPPER.map_point(Vector2(700, 713)' in fx
print('PASS: split capsule flex, compatible spark variant, timing, mapper and scoped effects (static only)')
