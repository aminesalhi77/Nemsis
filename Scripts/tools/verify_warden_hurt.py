#!/usr/bin/env python3
"""Offline structural checks only; no engine or visual verification."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2]
path='Assets/Mutants/WolfskinWarden/WolfskinWarden_Motion.json'
cur=load_motion(root/path)
prior=json.loads(subprocess.check_output(['git','show','51afa78:'+path],cwd=root))
for n,spec in prior['animations'].items():
    if n!='hurt': assert cur['animations'][n]==spec,n
for n in ('idle','flex','attack_terra','attack_umbra','attack_aether'):
    old=json.loads(subprocess.check_output(['git','show','51afa78:Assets/Mutants/WolfskinWarden/Animations/'+n+'.json'],cwd=root))
    assert cur['animations'][n]==old,n
clip=cur['animations']['hurt']
assert (clip['frames'],clip['fps'],clip['loop'],clip['interpolation'])==(18,24,False,'linear')
assert [p['frame'] for p in clip['poses']]==[0,2,3,5,7,10,13,16,18]
assert clip['poses'][0]['bones']==clip['poses'][-1]['bones']=={}
rig=json.loads((root/'Assets/Mutants/WolfskinWarden/WolfskinWarden_Rig.json').read_text())['parts']
assert rig['sword']['parent']=='hand_l' and rig['wolf_cowl']['parent']=='head' and rig['torso']['parent']==rig['hip']['parent']=='root'
for p in clip['poses']:
    assert set(p['bones'])<=set(rig)
    assert not set(p['bones']) & {'root','hip','thigh_l','thigh_r','shin_l','shin_r','boot_l','boot_r','sword','wolf_cowl'}
    assert abs(p['bones'].get('head',{}).get('angle',0))<=3
    assert abs(p['bones'].get('pelt',{}).get('angle',0))<=2
poses={p['frame']:p['bones'] for p in clip['poses']}
assert poses[3]['torso']['move'][0]>poses[5]['torso']['move'][0]
assert abs(poses[5]['head']['angle'])>abs(poses[3]['head']['angle'])
assert abs(poses[7]['pelt']['angle'])>abs(poses[3]['pelt']['angle'])
uri=cur['animation_files']['hurt'];s=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+uri+'")' in s and 'settings.get("warden_idle_mist", false)' in s
assert '_warden_hurt_flecks.call("sample", state, elapsed)' in s
assert '(art["torso"] as Sprite2D).add_child(_warden_hurt_flecks)' in s
fx=(root/'Scripts/Mutants/WardenHurtFlecks.gd').read_text()
assert 'animation_state == "hurt"' in fx and 'visible = _strength > 0.001' in fx
controller=(root/'Scripts/Managers/CombatVisualController.gd').read_text()
assert 'def_anim.play_animation(CombatSpriteAnimator.STATE_HURT)' in controller and 'def_anim.play_animation(CombatSpriteAnimator.STATE_DIE)' in controller
print('PASS: split phased hurt, planted tracks, scoped torso effect and other clips unchanged (static only)')
