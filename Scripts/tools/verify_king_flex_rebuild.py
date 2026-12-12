#!/usr/bin/env python3
"""Static scope/timing only; runtime and visuals need PC review."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2];path='Assets/Mutants/SkeletonKing/SkeletonKing_Motion.json'
d=load_motion(root/path);old=json.loads(subprocess.check_output(['git','show','12505a6:'+path],cwd=root))
for n,v in old['animations'].items():
    if n not in ('flex','attack_umbra','attack_terra','attack_mecha','hurt'): assert d['animations'][n]==v,n
raw=subprocess.check_output(['git','show','12505a6:Assets/Mutants/SkeletonKing/Animations/idle.json'],cwd=root)
assert d['animations']['idle']==json.loads(raw)
for k,v in old.items():
    if k not in ('animations','animation_files'): assert d[k]==v,k
c=d['animations']['flex'];assert (c['frames'],c['fps'],c['loop'],c['personality'],c['interpolation'])==(120,24,False,True,'linear')
assert [p['frame'] for p in c['poses']]==[0,12,24,36,48,60,70,82,96,108,120]
assert c['poses'][0]['bones']==c['poses'][-1]['bones']=={}
for p in c['poses']:
    assert set(p['bones'])<={'head','arm_r','cape','cape_r'} and all(abs(x['angle'])<=5 for x in p['bones'].values())
parts=json.loads((root/'Assets/Mutants/SkeletonKing/SkeletonKing_Rig.json').read_text())['parts']
assert parts['crown']['parent']=='head' and parts['hand_r']['parent']=='arm_r'
assert parts['staff']['parent']=='hand_l' and parts['hand_l']['parent']=='arm_l'
rig=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+d['animation_files']['flex']+'")' in rig
section=rig.split('if bool(settings.get("king_idle_field", false)):',1)[1].split('if bool(settings.get("king_ambient", false)):',1)[0]
assert 'SkeletonKingFlexField.gd' in section and '_king_flex_field.call("setup", master_size)' in section
assert '_king_flex_field.call("sample", state, elapsed)' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
field=(root/'Scripts/Mutants/SkeletonKingFlexField.gd').read_text()
assert 'visible = animation_state == "flex"' in field and 'smoothstep(3.0, 4.3, elapsed)' in field
print('PASS: split royal personality, scoped crest and preserved clips (static only)')
