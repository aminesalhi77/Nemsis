#!/usr/bin/env python3
"""Offline static checks: no engine execution or visual proof."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2]
path='Assets/Mutants/CrystallineSovereign/Sovereign_Motion.json'
cur=load_motion(root/path)
base=json.loads(subprocess.check_output(['git','show','5d8ab5d:'+path],cwd=root))
for k,v in base['animations'].items():
    if k not in ('attack_umbra', 'attack_aether', 'attack_terra', 'hurt'): assert cur['animations'][k]==v,k
for name in ('idle','flex','attack_prism'):
    old=json.loads(subprocess.check_output(['git','show','5d8ab5d:Assets/Mutants/CrystallineSovereign/Animations/'+name+'.json'],cwd=root))
    assert cur['animations'][name]==old,name
clip=cur['animations']['attack_umbra']
assert (clip['frames'],clip['fps'],clip['release'],clip['impact'],clip['sustain_end'])==(72,24,24,34,46)
assert (clip['gene'],clip['delivery'],clip['socket'],clip['vfx_style'])==('Umbra','ranged','head','sovereign_voidflame')
assert [p['frame'] for p in clip['poses']]==[0,8,16,21,24,34,40,46,54,64,72]
assert clip['poses'][0]['bones']==clip['poses'][-1]['bones']=={}
rig=json.loads((root/'Assets/Mutants/CrystallineSovereign/Sovereign_Rig.json').read_text())['parts']
assert rig['head']['parent']=='torso' and rig['jaw']['parent']=='head'
for p in clip['poses']:
    assert set(p['bones'])<=set(rig)
    assert not set(p['bones']) & {'root','hip','thigh_l','thigh_r','shin_l','shin_r','boot_l','boot_r','sword'}
    assert abs(p['bones'].get('jaw',{}).get('angle',0))<=8
    for n in ('tail_base','tail_tip'): assert abs(p['bones'].get(n,{}).get('angle',0))<=3
uri=cur['animation_files']['attack_umbra']
assert 'preload("'+uri+'")' in (root/'Scripts/Mutants/MutantRig.gd').read_text()
s=(root/'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'str(context["identity"]) == "CrystallineSovereign" and str(spec.get("vfx_style", "")) == "sovereign_voidflame"' in s
assert '_sovereign_void_charge(muzzle, context["feet"]' in s
assert '_sovereign_void_stream(muzzle, muzzle.lerp(target, reach), fade)' in s
assert 'if seconds >= contact:' in s and '_sovereign_void_impact(target, direction, age' in s
assert '"animation": "attack_umbra"' in (root/'Data/mutants.json').read_text()
assert 'contact_sent = true' in (root/'Scripts/Mutants/AttackDirector.gd').read_text()
assert 'if delivery not in ["melee", "leap"]:\n\t\treturn home' in (root/'Scripts/Mutants/MoveChoreography.gd').read_text()
print('PASS: scoped ranged Umbra clip, muzzle hierarchy, contact, VFX and untouched other clips (static only)')
