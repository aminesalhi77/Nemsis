#!/usr/bin/env python3
"""Static structural checks only; no runtime or visual approval."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2]
path='Assets/Mutants/WolfskinWarden/WolfskinWarden_Motion.json'
cur=load_motion(root/path)
prior=json.loads(subprocess.check_output(['git','show','26fcc1f:'+path],cwd=root))
for n,spec in prior['animations'].items():
    if n not in ('attack_aether', 'hurt'): assert cur['animations'][n]==spec,n
for n in ('idle','flex','attack_terra','attack_umbra'):
    old=json.loads(subprocess.check_output(['git','show','26fcc1f:Assets/Mutants/WolfskinWarden/Animations/'+n+'.json'],cwd=root))
    assert cur['animations'][n]==old,n
clip=cur['animations']['attack_aether']
assert (clip['frames'],clip['fps'],clip['release'],clip['impact'])==(72,24,35,38)
assert (clip['gene'],clip['delivery'],clip['socket'],clip['vfx_style'])==('Aether','leap','sword','warden_skyfall')
assert (clip['travel_start'],clip['apex'],clip['recover'],clip['trail_start'],clip['trail_end'])==(12,27,48,30,43)
assert [p['frame'] for p in clip['poses']]==[0,6,12,20,27,30,35,38,43,48,60,72]
assert clip['poses'][0]['bones']==clip['poses'][-1]['bones']=={}
rig=json.loads((root/'Assets/Mutants/WolfskinWarden/WolfskinWarden_Rig.json').read_text())['parts']
assert rig['sword']['parent']=='hand_l' and rig['wolf_cowl']['parent']=='head'
for p in clip['poses']:
    assert set(p['bones'])<=set(rig)
    assert not set(p['bones']) & {'root','hip','thigh_l','thigh_r','shin_l','shin_r','boot_l','boot_r','sword','wolf_cowl'}
    assert abs(p['bones'].get('pelt',{}).get('angle',0))<=2
uri=cur['animation_files']['attack_aether']
assert 'preload("'+uri+'")' in (root/'Scripts/Mutants/MutantRig.gd').read_text()
s=(root/'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'str(context["identity"]) == "WolfskinWarden" and str(spec.get("vfx_style", "")) == "warden_skyfall"' in s
for call in ('_warden_skyfall_charge(muzzle, home','_warden_skyfall_blade(spec, frame, muzzle, direction)','_warden_skyfall_ascent(context["feet"]','_warden_skyfall_impact(target, age)'): assert call in s
assert 'if seconds >= contact:' in s
w=next(m for m in json.loads((root/'Data/mutants.json').read_text())['mutants'] if m['id']=='mutant_072')
assert w['rarity']=='Epic' and [a['animation'] for a in w['gene_attacks']]==['attack_terra','attack_umbra','attack_aether']
assert 'contact_sent = true' in (root/'Scripts/Mutants/AttackDirector.gd').read_text()
assert 'if delivery == "leap":' in (root/'Scripts/Mutants/MoveChoreography.gd').read_text()
print('PASS: scoped Aether leap, contact, sword hierarchy and preserved other clips (static only)')
