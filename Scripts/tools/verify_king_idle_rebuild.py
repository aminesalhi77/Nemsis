#!/usr/bin/env python3
"""Static-only contract; engine playback and joint continuity need PC review."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2];path='Assets/Mutants/SkeletonKing/SkeletonKing_Motion.json'
d=load_motion(root/path);old=json.loads(subprocess.check_output(['git','show','dc47d5b:'+path],cwd=root))
for n,v in old['animations'].items():
    if n not in ('idle','flex','attack_umbra','attack_terra','attack_mecha','hurt'): assert d['animations'][n]==v,n
for k,v in old.items():
    if k!='animations': assert d[k]==v,k
c=d['animations']['idle'];assert (c['frames'],c['fps'],c['loop'],c['interpolation'])==(192,24,True,'linear')
assert [p['frame'] for p in c['poses']]==list(range(0,193,16))
assert c['poses'][0]['bones']==c['poses'][-1]['bones']
for p in c['poses']:
    assert set(p['bones'])=={'head','cape','cape_r'} and all(abs(x['angle'])<=2.15 for x in p['bones'].values())
assert len({p['bones']['head']['angle'] for p in c['poses']})>5
parts=json.loads((root/'Assets/Mutants/SkeletonKing/SkeletonKing_Rig.json').read_text())['parts']
assert parts['crown']['parent']=='head' and parts['head']['parent']=='torso'
assert parts['staff']['parent']=='hand_l' and parts['hand_l']['parent']=='arm_l'
rig=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+d['animation_files']['idle']+'")' in rig and d['king_idle_field'] is True
assert 'if bool(settings.get("king_idle_field", false)):' in rig and '_king_idle_field.call("sample", state, elapsed)' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
field=(root/'Scripts/Mutants/SkeletonKingIdleField.gd').read_text()
assert 'visible = animation_state == "idle"' in field and '8.0' in field
print('PASS: split King idle, planted controls, scoped looping sigil and preserved clips (static only)')
