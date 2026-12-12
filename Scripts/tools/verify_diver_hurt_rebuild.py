#!/usr/bin/env python3
"""Static-only guard; engine and visual review remain necessary."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2];path='Assets/Mutants/AbyssalDiver/AbyssalDiver_Motion.json'
d=load_motion(root/path);old=json.loads(subprocess.check_output(['git','show','a308b3a:'+path],cwd=root))
for n,v in old['animations'].items():
    if n!='hurt': assert d['animations'][n]==v,n
for n in ('idle','flex','attack_aqua','attack_mecha','attack_umbra'):
    raw=subprocess.check_output(['git','show',f'a308b3a:Assets/Mutants/AbyssalDiver/Animations/{n}.json'],cwd=root)
    assert d['animations'][n]==json.loads(raw),n
for k,v in old.items():
    if k not in ('animations','animation_files'): assert d[k]==v,k
c=d['animations']['hurt'];assert (c['frames'],c['fps'],c['loop'])==(22,24,False)
assert [p['frame'] for p in c['poses']]==[0,2,4,7,10,14,18,20,22]
assert c['poses'][0]['bones']==c['poses'][-1]['bones']=={}
for p in c['poses']:
    assert set(p['bones'])<={'head','arm_l','arm_r'} and all(abs(x['angle'])<=5 for x in p['bones'].values())
parts=json.loads((root/'Assets/Mutants/AbyssalDiver/AbyssalDiver_Rig.json').read_text())['parts']
assert parts['head']['parent']=='torso' and parts['claw_l']['parent']=='arm_l' and parts['claw_r']['parent']=='arm_r'
rig=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+d['animation_files']['hurt']+'")' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
section=rig.split('if bool(settings.get("diver_idle_field", false)):',1)[1].split('if bool(settings.get("diver_ambient", false)):',1)[0]
assert 'AbyssalDiverHurtField.gd' in section and '_diver_hurt_field.call("setup", master_size)' in section
assert '_diver_hurt_field.call("sample", state, elapsed)' in rig
field=(root/'Scripts/Mutants/AbyssalDiverHurtField.gd').read_text()
assert 'visible = animation_state == "hurt"' in field and '1.0 - smoothstep(.05, .7, elapsed)' in field
print('PASS: split diver hurt, scoped pressure ripple, preserved clips and shared defeat (static only)')
