#!/usr/bin/env python3
"""Structural static checks only; no runtime or visual verification."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2]
path='Assets/Mutants/CrystallineSovereign/Sovereign_Motion.json'
cur=load_motion(root/path)
base=json.loads(subprocess.check_output(['git','show','55d7e6a:'+path],cwd=root))
for k,v in base['animations'].items():
    if k not in ('attack_terra', 'hurt'): assert cur['animations'][k]==v,k
for n in ('idle','flex','attack_prism','attack_umbra','attack_aether'):
    prior=json.loads(subprocess.check_output(['git','show','55d7e6a:Assets/Mutants/CrystallineSovereign/Animations/'+n+'.json'],cwd=root))
    assert cur['animations'][n]==prior,n
clip=cur['animations']['attack_terra']
assert (clip['frames'],clip['fps'],clip['release'],clip['impact'])==(68,24,28,38)
assert (clip['gene'],clip['delivery'],clip['socket'],clip['vfx_style'])==('Terra','ground_wave','sword','sovereign_faultbreaker')
assert (clip['recover'],clip['trail_start'],clip['trail_end'])==(48,23,32)
assert [p['frame'] for p in clip['poses']]==[0,8,16,20,23,28,32,38,48,58,68]
assert clip['poses'][0]['bones']==clip['poses'][-1]['bones']=={}
rig=json.loads((root/'Assets/Mutants/CrystallineSovereign/Sovereign_Rig.json').read_text())['parts']
assert rig['sword']['parent']=='hand_l'
for p in clip['poses']:
    assert set(p['bones'])<=set(rig)
    assert not set(p['bones']) & {'root','hip','thigh_l','thigh_r','shin_l','shin_r','boot_l','boot_r','sword'}
    for n in ('tail_base','tail_tip'): assert abs(p['bones'].get(n,{}).get('angle',0))<=3
uri=cur['animation_files']['attack_terra']
assert 'preload("'+uri+'")' in (root/'Scripts/Mutants/MutantRig.gd').read_text()
s=(root/'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'str(context["identity"]) == "CrystallineSovereign" and str(spec.get("vfx_style", "")) == "sovereign_faultbreaker"' in s
for call in ('_sovereign_fault_charge(muzzle, home','_sovereign_fault_wave(home, target, release, contact)','_sovereign_fault_impact(target, age)'): assert call in s
assert 'if seconds >= contact:' in s and 'lerpf(release, contact, u)' in s
assert '"animation": "attack_terra"' in (root/'Data/mutants.json').read_text()
assert 'contact_sent = true' in (root/'Scripts/Mutants/AttackDirector.gd').read_text()
assert 'if delivery not in ["melee", "leap"]:\n\t\treturn home' in (root/'Scripts/Mutants/MoveChoreography.gd').read_text()
print('PASS: separate Terra wave, scoped VFX, contact, planted tracks and preserved other clips (static only)')
