#!/usr/bin/env python3
"""Static structural checks only; not visual or runtime verification."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2]
path='Assets/Mutants/WolfskinWarden/WolfskinWarden_Motion.json'
cur=load_motion(root/path)
prior=json.loads(subprocess.check_output(['git','show','682ba8c:'+path],cwd=root))
for n,spec in prior['animations'].items():
    if n not in ('attack_terra', 'attack_umbra', 'attack_aether', 'hurt'): assert cur['animations'][n]==spec,n
for n in ('idle','flex'):
    old=json.loads(subprocess.check_output(['git','show','682ba8c:Assets/Mutants/WolfskinWarden/Animations/'+n+'.json'],cwd=root))
    assert cur['animations'][n]==old,n
clip=cur['animations']['attack_terra']
assert (clip['frames'],clip['fps'],clip['release'],clip['impact'])==(56,24,20,22)
assert (clip['gene'],clip['delivery'],clip['socket'],clip['vfx_style'])==('Terra','melee','sword','warden_faultline_executioner')
assert (clip['travel_start'],clip['recover'],clip['trail_start'],clip['trail_end'])==(12,32,18,27)
assert [p['frame'] for p in clip['poses']]==[0,6,12,18,20,22,27,32,43,50,56]
assert clip['poses'][0]['bones']==clip['poses'][-1]['bones']=={}
rig=json.loads((root/'Assets/Mutants/WolfskinWarden/WolfskinWarden_Rig.json').read_text())['parts']
assert rig['sword']['parent']=='hand_l' and rig['wolf_cowl']['parent']=='head'
for p in clip['poses']:
    assert set(p['bones'])<=set(rig)
    assert not set(p['bones']) & {'root','hip','thigh_l','thigh_r','shin_l','shin_r','boot_l','boot_r','sword','wolf_cowl'}
    assert abs(p['bones'].get('pelt',{}).get('angle',0))<=2
uri=cur['animation_files']['attack_terra'];loader=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+uri+'")' in loader
s=(root/'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'str(context["identity"]) == "WolfskinWarden" and str(spec.get("vfx_style", "")) == "warden_faultline_executioner"' in s
for call in ('_warden_fault_charge(muzzle, context["feet"]','_warden_fault_trail(spec, frame, muzzle, direction)','_warden_fault_impact(target, direction, age)'): assert call in s
assert 'if seconds >= contact:' in s
catalog=json.loads((root/'Data/mutants.json').read_text())['mutants']
w=next(m for m in catalog if m['id']=='mutant_072')
assert w['rarity']=='Epic' and [x['animation'] for x in w['gene_attacks']]==['attack_terra','attack_umbra','attack_aether']
assert 'contact_sent = true' in (root/'Scripts/Mutants/AttackDirector.gd').read_text()
print('PASS: scoped Terra melee, contact, sword hierarchy, unchanged other clips and Epic catalog (static only)')
