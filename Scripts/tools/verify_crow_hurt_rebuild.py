#!/usr/bin/env python3
"""Offline structural checks; no runtime or visual approval."""
import json, subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2]
path='Assets/Mutants/CrowReactor/CrowReactor_Motion.json'
cur=load_motion(root/path)
old=json.loads(subprocess.check_output(['git','show','0744d49:'+path],cwd=root))
for n,v in old['animations'].items():
    if n!='hurt': assert cur['animations'][n]==v,n
for n in ('idle','flex','flex_spark','attack_mecha','attack_umbra','attack_pyro'):
    raw=subprocess.check_output(['git','show',f'0744d49:Assets/Mutants/CrowReactor/Animations/{n}.json'],cwd=root)
    assert cur['animations'][n]==json.loads(raw),n
for k,v in old.items():
    if k not in ('animations','animation_files'): assert cur[k]==v,k
c=cur['animations']['hurt']
assert (c['frames'],c['fps'],c['loop'],c['interpolation'])==(36,24,False,'linear')
assert [p['frame'] for p in c['poses']]==[0,2,3,7,11,15,20,25,30,36]
assert c['poses'][0]['bones']==c['poses'][-1]['bones']=={}
parts=json.loads((root/'Assets/Mutants/CrowReactor/CrowReactor_Rig.json').read_text())['parts']
for p in c['poses']:
    assert set(p['bones'])<=set(parts) and not set(p['bones']) & {'root','leg_l','leg_r'}
    assert all(abs(v['angle'])<=12 for v in p['bones'].values())
rig=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+cur['animation_files']['hurt']+'")' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
assert 'effect.position = root_pose * CROW_SURFACE_MAPPER.map_point' in rig
fx=(root/'Scripts/Mutants/CrowReactorIdle.gd').read_text()
assert 'if leak > 0.0:\n\t\t# Hurt-only pressure pulse' in fx and 'if state == "hurt" else 0.0' in fx
controller=(root/'Scripts/Managers/CombatVisualController.gd').read_text()
assert 'def_anim.play_animation(CombatSpriteAnimator.STATE_HURT)' in controller and 'def_anim.play_animation(CombatSpriteAnimator.STATE_DIE)' in controller
print('PASS: split planted hurt, scoped mapped vent pulse, shared defeat and preserved clips (static only)')
