#!/usr/bin/env python3
"""Static scope and timing checks only; no engine execution or visual proof."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2]
path='Assets/Mutants/CrystallineSovereign/Sovereign_Motion.json'
cur=load_motion(root/path)
base=json.loads(subprocess.check_output(['git','show','83105fd:'+path],cwd=root))
for k,v in base['animations'].items():
    if k!='hurt': assert cur['animations'][k]==v,k
for n in ('idle','flex','attack_prism','attack_umbra','attack_aether','attack_terra'):
    prior=json.loads(subprocess.check_output(['git','show','83105fd:Assets/Mutants/CrystallineSovereign/Animations/'+n+'.json'],cwd=root))
    assert cur['animations'][n]==prior,n
clip=cur['animations']['hurt']
assert (clip['frames'],clip['fps'],clip['loop'],clip['interpolation'])==(18,24,False,'linear')
assert [p['frame'] for p in clip['poses']]==[0,2,3,5,7,10,13,16,18]
assert clip['poses'][0]['bones']==clip['poses'][-1]['bones']=={}
rig=json.loads((root/'Assets/Mutants/CrystallineSovereign/Sovereign_Rig.json').read_text())['parts']
assert rig['sword']['parent']=='hand_l' and rig['torso']['parent']==rig['hip']['parent']=='root'
for p in clip['poses']:
    assert set(p['bones'])<=set(rig)
    assert not set(p['bones']) & {'root','hip','thigh_l','thigh_r','shin_l','shin_r','boot_l','boot_r','sword'}
    for n in ('tail_base','tail_tip'): assert abs(p['bones'].get(n,{}).get('angle',0))<=3
poses={p['frame']:p['bones'] for p in clip['poses']}
assert poses[3]['torso']['move'][0]>poses[5]['torso']['move'][0]
assert abs(poses[5]['head']['angle'])>abs(poses[3]['head']['angle'])
assert abs(poses[7]['forearm_l']['angle'])>abs(poses[3]['forearm_l']['angle'])
uri=cur['animation_files']['hurt']
loader=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+uri+'")' in loader
assert '_sovereign_hurt_crystals.call("sample", state, elapsed)' in loader
assert '(art["torso"] as Sprite2D).add_child(_sovereign_hurt_crystals)' in loader
fx=(root/'Scripts/Mutants/SovereignHurtCrystals.gd').read_text()
assert 'animation_state == "hurt"' in fx and 'visible = _strength > 0.001' in fx
controller=(root/'Scripts/Managers/CombatVisualController.gd').read_text()
assert 'def_anim.play_animation(CombatSpriteAnimator.STATE_HURT)' in controller and 'def_anim.play_animation(CombatSpriteAnimator.STATE_DIE)' in controller
print('PASS: separate phased hurt, planted tracks, scoped torso VFX and preserved other clips (static only)')
