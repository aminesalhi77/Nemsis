#!/usr/bin/env python3
"""Static-only guard; runtime and visual review still required."""
import json, subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2];path='Assets/Mutants/DreadCavalier/DreadCavalier_Motion.json'
d=load_motion(root/path);old=json.loads(subprocess.check_output(['git','show','9366b2f:'+path],cwd=root))
for n,v in old['animations'].items():
    if n!='hurt': assert d['animations'][n]==v,n
for n in ('idle','flex','attack_umbra','attack_terra','attack_aether','attack_pyro'):
    raw=subprocess.check_output(['git','show',f'9366b2f:Assets/Mutants/DreadCavalier/Animations/{n}.json'],cwd=root)
    assert d['animations'][n]==json.loads(raw),n
for k,v in old.items():
    if k not in ('animations','animation_files'): assert d[k]==v,k
c=d['animations']['hurt'];assert (c['frames'],c['fps'],c['loop'])==(24,24,False)
assert [p['frame'] for p in c['poses']]==[0,2,4,7,10,14,18,21,24]
assert c['poses'][0]['bones']==c['poses'][-1]['bones']=={}
allowed={'horse_neck','horse_head','rider_head','tail','cloak','mane'}
for p in c['poses']:
    assert set(p['bones'])<=allowed and all(abs(v['angle'])<=5 for v in p['bones'].values())
parts=json.loads((root/'Assets/Mutants/DreadCavalier/DreadCavalier_Rig.json').read_text())['parts']
assert parts['rider']['parent']=='horse_body' and parts['horse_head']['parent']=='horse_neck'
assert parts['scythe']['parent']=='rider_hand_l' and parts['rider_hand_l']['parent']=='rider_arm_l'
rig=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+d['animation_files']['hurt']+'")' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
section=rig.split('if bool(settings.get("cavalier_idle_field", false)):',1)[1].split('if bool(settings.get("cavalier_ambient", false)):',1)[0]
assert 'DreadCavalierHurtField.gd' in section and '_cavalier_hurt_field.call("setup", master_size)' in section
assert '_cavalier_hurt_field.call("sample", state, elapsed)' in rig
field=(root/'Scripts/Mutants/DreadCavalierHurtField.gd').read_text()
assert 'visible = animation_state == "hurt"' in field and '1.0 - smoothstep(.05, .75, elapsed)' in field
print('PASS: split mounted hurt, scoped sampled ripple, preserved clips and shared defeat (static only)')
