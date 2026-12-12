#!/usr/bin/env python3
"""Static-only scope and data tests; does not run Godot or render."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2]
path='Assets/Mutants/CrystallineSovereign/Sovereign_Motion.json'
cur=load_motion(root/path)
prior=json.loads(subprocess.check_output(['git','show','6dc1352:'+path],cwd=root))
for k,v in prior['animations'].items():
    if k not in ('attack_prism', 'attack_umbra', 'attack_aether', 'attack_terra', 'hurt'): assert cur['animations'][k]==v,k
for name in ('idle','flex'):
    old=json.loads(subprocess.check_output(['git','show','6dc1352:Assets/Mutants/CrystallineSovereign/Animations/'+name+'.json'],cwd=root))
    assert cur['animations'][name]==old,name
clip=cur['animations']['attack_prism']
assert (clip['frames'],clip['fps'],clip['release'],clip['impact'])==(56,24,24,24)
assert (clip['gene'],clip['delivery'],clip['socket'],clip['vfx_style'])==('Prism','melee','sword','sovereign_prism_cleave')
assert (clip['travel_start'],clip['recover'],clip['trail_start'],clip['trail_end'])==(14,34,19,30)
assert [p['frame'] for p in clip['poses']]==[0,7,14,19,24,28,34,44,56]
assert clip['poses'][0]['bones']==clip['poses'][-1]['bones']=={}
rig=json.loads((root/'Assets/Mutants/CrystallineSovereign/Sovereign_Rig.json').read_text())
assert rig['parts']['sword']['parent']=='hand_l'
for p in clip['poses']:
    assert set(p['bones'])<=set(rig['parts'])
    assert not set(p['bones']) & {'root','hip','thigh_l','thigh_r','shin_l','shin_r','boot_l','boot_r','sword'}
    for name in ('tail_base','tail_tip'): assert abs(p['bones'].get(name,{}).get('angle',0))<=4
uri=cur['animation_files']['attack_prism']
assert 'preload("'+uri+'")' in (root/'Scripts/Mutants/MutantRig.gd').read_text()
s=(root/'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'str(context["identity"]) == "CrystallineSovereign" and str(spec.get("vfx_style", "")) == "sovereign_prism_cleave"' in s
assert '_sovereign_cleave_charge(muzzle, context["feet"]' in s
assert '_sovereign_cleave_trail(spec, frame, muzzle, direction)' in s
assert 'if seconds >= contact:' in s and '_sovereign_cleave_impact(target, direction, age)' in s
assert '"animation": "attack_prism"' in (root/'Data/mutants.json').read_text()
assert 'contact_sent = true' in (root/'Scripts/Mutants/AttackDirector.gd').read_text()
print('PASS: separate cleave, contact, identity-scoped VFX, planted tracks and other clips unchanged (static only)')
