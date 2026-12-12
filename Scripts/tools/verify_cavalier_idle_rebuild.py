#!/usr/bin/env python3
"""Static contracts only; does not verify continuity or engine playback."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2];path='Assets/Mutants/DreadCavalier/DreadCavalier_Motion.json'
d=load_motion(root/path);old=json.loads(subprocess.check_output(['git','show','260e922:'+path],cwd=root))
for n,v in old['animations'].items():
    if n not in ('idle','flex','attack_umbra','attack_terra','attack_aether','attack_pyro','hurt'): assert d['animations'][n]==v,n
for k,v in old.items():
    if k!='animations': assert d[k]==v,k
c=d['animations']['idle'];assert (c['frames'],c['fps'],c['loop'],c['interpolation'])==(144,24,True,'linear')
assert [p['frame'] for p in c['poses']]==list(range(0,145,12))
assert c['poses'][0]['bones']==c['poses'][-1]['bones']
allowed={'horse_neck','horse_head','rider_head','mane','tail','cloak'}
for p in c['poses']:
    assert set(p['bones'])==allowed
    assert all(abs(v['angle'])<=2.5 for v in p['bones'].values())
assert len({p['bones']['horse_neck']['angle'] for p in c['poses']})>5
rig=json.loads((root/'Assets/Mutants/DreadCavalier/DreadCavalier_Rig.json').read_text())['parts']
assert rig['rider']['parent']=='horse_body' and rig['scythe']['parent']=='rider_hand_l'
assert rig['horse_head']['parent']=='horse_neck' and rig['horse_neck']['parent']=='horse_body'
s=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+d['animation_files']['idle']+'")' in s
assert '_cavalier_idle_field.call("sample", state, elapsed)' in s
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in s
field=(root/'Scripts/Mutants/DreadCavalierIdleField.gd').read_text()
assert 'visible = animation_state == "idle"' in field and '6.0' in field
print('PASS: split mounted idle, planted control tracks, scoped haze and preserved clips (static only)')
