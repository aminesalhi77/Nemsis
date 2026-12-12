#!/usr/bin/env python3
"""Offline scope and timing contracts, not runtime or visual validation."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2];path='Assets/Mutants/DreadCavalier/DreadCavalier_Motion.json'
d=load_motion(root/path);old=json.loads(subprocess.check_output(['git','show','f2ac709:'+path],cwd=root))
for n,v in old['animations'].items():
    if n not in ('flex','attack_umbra','attack_terra','attack_aether','attack_pyro','hurt'): assert d['animations'][n]==v,n
raw=subprocess.check_output(['git','show','f2ac709:Assets/Mutants/DreadCavalier/Animations/idle.json'],cwd=root)
assert d['animations']['idle']==json.loads(raw)
for k,v in old.items():
    if k not in ('animations','animation_files'): assert d[k]==v,k
c=d['animations']['flex'];assert (c['frames'],c['fps'],c['loop'],c['personality'],c['interpolation'])==(120,24,False,True,'linear')
assert [p['frame'] for p in c['poses']]==[0,12,24,30,42,55,65,76,90,104,120]
assert c['poses'][0]['bones']==c['poses'][-1]['bones']=={}
allowed={'horse_neck','horse_head','rider_head','rider_arm_r','rider_hand_r','mane','tail','cloak'}
for p in c['poses']:
    assert set(p['bones'])<=allowed
    assert all(abs(v['angle'])<=6 for v in p['bones'].values())
parts=json.loads((root/'Assets/Mutants/DreadCavalier/DreadCavalier_Rig.json').read_text())['parts']
assert parts['scythe']['parent']=='rider_hand_l' and parts['rider_hand_l']['parent']=='rider_arm_l'
assert parts['rider']['parent']=='horse_body' and parts['horse_head']['parent']=='horse_neck'
rig=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+d['animation_files']['flex']+'")' in rig
assert '_cavalier_flex_field.call("sample", state, elapsed)' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
field=(root/'Scripts/Mutants/DreadCavalierFlexField.gd').read_text()
assert 'visible = animation_state == "flex"' in field and 'smoothstep(.6, 1.3, elapsed)' in field
print('PASS: split mounted personality, scoped crest and preserved clips (static only)')
