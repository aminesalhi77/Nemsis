#!/usr/bin/env python3
"""Static-only contract; runtime and visual continuity require PC review."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2];path='Assets/Mutants/Prism/Prism_Motion.json'
d=load_motion(root/path);old=json.loads(subprocess.check_output(['git','show','f907899:'+path],cwd=root))
for n,v in old['animations'].items():
    if n not in ('idle','flex','attack_prism','hurt'): assert d['animations'][n]==v,n
for k,v in old.items():
    if k!='animations': assert d[k]==v,k
c=d['animations']['idle'];assert (c['frames'],c['fps'],c['loop'],c['interpolation'])==(144,24,True,'linear')
assert [p['frame'] for p in c['poses']]==list(range(0,145,12))
assert c['poses'][0]['bones']==c['poses'][-1]['bones']
for p in c['poses']:
    assert set(p['bones'])=={'head','arm_l','arm_r','tail'} and all(abs(x['angle'])<=2.05 for x in p['bones'].values())
assert len({p['bones']['head']['angle'] for p in c['poses']})>5
parts=json.loads((root/'Assets/Mutants/Prism/Prism_Rig.json').read_text())['parts']
assert parts['head']['parent']=='torso' and parts['arm_l']['parent']=='torso' and parts['arm_r']['parent']=='torso' and parts['tail']['parent']=='root'
rig=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+d['animation_files']['idle']+'")' in rig and d['prism_idle_field'] is True
assert 'if bool(settings.get("prism_idle_field", false)):' in rig and '_prism_idle_field.call("sample", state, elapsed)' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
field=(root/'Scripts/Mutants/PrismIdleField.gd').read_text()
assert 'visible = animation_state == "idle"' in field and '6.0' in field
print('PASS: split Prism idle, planted controls, scoped rainbow glints and preserved clips (static only)')
