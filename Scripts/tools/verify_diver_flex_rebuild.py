#!/usr/bin/env python3
"""Static-only guard; engine behavior and visual continuity need PC review."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2];path='Assets/Mutants/AbyssalDiver/AbyssalDiver_Motion.json'
d=load_motion(root/path);old=json.loads(subprocess.check_output(['git','show','62f8d97:'+path],cwd=root))
for n,v in old['animations'].items():
    if n not in ('flex','attack_aqua','attack_mecha','attack_umbra','hurt'): assert d['animations'][n]==v,n
raw=subprocess.check_output(['git','show','62f8d97:Assets/Mutants/AbyssalDiver/Animations/idle.json'],cwd=root)
assert d['animations']['idle']==json.loads(raw)
for k,v in old.items():
    if k not in ('animations','animation_files'): assert d[k]==v,k
c=d['animations']['flex'];assert (c['frames'],c['fps'],c['loop'],c['personality'],c['interpolation'])==(120,24,False,True,'linear')
assert [p['frame'] for p in c['poses']]==[0,12,24,36,48,60,75,88,100,110,120]
assert c['poses'][0]['bones']==c['poses'][-1]['bones']=={}
for p in c['poses']:
    assert set(p['bones'])<={'head','arm_r'} and all(abs(x['angle'])<=5 for x in p['bones'].values())
parts=json.loads((root/'Assets/Mutants/AbyssalDiver/AbyssalDiver_Rig.json').read_text())['parts']
assert parts['head']['parent']=='torso' and parts['claw_r']['parent']=='arm_r' and parts['arm_r']['parent']=='shoulder_r'
rig=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+d['animation_files']['flex']+'")' in rig
section=rig.split('if bool(settings.get("diver_idle_field", false)):',1)[1].split('if bool(settings.get("diver_ambient", false)):',1)[0]
assert 'AbyssalDiverFlexField.gd' in section and '_diver_flex_field.call("setup", master_size)' in section
assert '_diver_flex_field.call("sample", state, elapsed)' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
field=(root/'Scripts/Mutants/AbyssalDiverFlexField.gd').read_text()
assert 'visible = animation_state == "flex"' in field and 'smoothstep(3.1, 4.35, elapsed)' in field
assert 'if state == "flex":' in (root/'Scripts/Mutants/AbyssalDiverAmbient.gd').read_text()
print('PASS: split diver personality, scoped halo, preserved clips and shared defeat (static only)')
