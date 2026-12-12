#!/usr/bin/env python3
"""Offline structural checks only; not engine or visual verification."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2]
path='Assets/Mutants/CrystallineSovereign/Sovereign_Motion.json'
cur=load_motion(root/path)
base=json.loads(subprocess.check_output(['git','show','131d475:'+path],cwd=root))
for k,v in base['animations'].items():
    if k not in ('attack_aether', 'attack_terra', 'hurt'): assert cur['animations'][k]==v,k
for n in ('idle','flex','attack_prism','attack_umbra'):
    prior=json.loads(subprocess.check_output(['git','show','131d475:Assets/Mutants/CrystallineSovereign/Animations/'+n+'.json'],cwd=root))
    assert cur['animations'][n]==prior,n
clip=cur['animations']['attack_aether']
assert (clip['frames'],clip['fps'],clip['impact'],clip['release'])==(72,24,38,38)
assert (clip['gene'],clip['delivery'],clip['socket'],clip['vfx_style'])==('Aether','leap','sword','sovereign_aetherfall')
assert (clip['travel_start'],clip['apex'],clip['recover'],clip['trail_start'],clip['trail_end'])==(10,27,47,31,43)
assert [p['frame'] for p in clip['poses']]==[0,6,10,18,27,31,38,43,47,58,72]
assert clip['poses'][0]['bones']==clip['poses'][-1]['bones']=={}
rig=json.loads((root/'Assets/Mutants/CrystallineSovereign/Sovereign_Rig.json').read_text())['parts']
assert rig['sword']['parent']=='hand_l'
for p in clip['poses']:
    assert set(p['bones'])<=set(rig)
    assert not set(p['bones']) & {'root','hip','thigh_l','thigh_r','shin_l','shin_r','boot_l','boot_r','sword'}
    for n in ('tail_base','tail_tip'): assert abs(p['bones'].get(n,{}).get('angle',0))<=3
uri=cur['animation_files']['attack_aether']
assert 'preload("'+uri+'")' in (root/'Scripts/Mutants/MutantRig.gd').read_text()
s=(root/'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'str(context["identity"]) == "CrystallineSovereign" and str(spec.get("vfx_style", "")) == "sovereign_aetherfall"' in s
for call in ('_sovereign_aether_charge(muzzle, home','_sovereign_aether_blade(spec, frame, muzzle, direction)','_sovereign_aether_ascent(context["feet"]','_sovereign_aether_impact(target, age)'): assert call in s
assert 'if seconds >= contact:' in s
assert '"animation": "attack_aether"' in (root/'Data/mutants.json').read_text()
assert 'contact_sent = true' in (root/'Scripts/Mutants/AttackDirector.gd').read_text()
assert 'if delivery == "leap":' in (root/'Scripts/Mutants/MoveChoreography.gd').read_text()
print('PASS: scoped leap clip, contact, sword hierarchy, VFX and unchanged other clips (static only)')
