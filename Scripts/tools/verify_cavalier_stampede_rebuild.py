#!/usr/bin/env python3
"""Static scope/timing only; not runtime or visual validation."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2];path='Assets/Mutants/DreadCavalier/DreadCavalier_Motion.json'
d=load_motion(root/path);old=json.loads(subprocess.check_output(['git','show','d2dc54c:'+path],cwd=root))
for n,v in old['animations'].items():
    if n not in ('attack_terra','attack_aether','attack_pyro','hurt'): assert d['animations'][n]==v,n
for n in ('idle','flex','attack_umbra'):
    raw=subprocess.check_output(['git','show',f'd2dc54c:Assets/Mutants/DreadCavalier/Animations/{n}.json'],cwd=root)
    assert d['animations'][n]==json.loads(raw),n
for k,v in old.items():
    if k not in ('animations','animation_files'): assert d[k]==v,k
c=d['animations']['attack_terra'];assert (c['frames'],c['fps'],c['release'],c['impact'])==(60,24,18,30)
assert (c['gene'],c['delivery'],c['socket'],c['tip'],c['loop'],c['interpolation'])==('Terra','ground_wave','scythe',[-230,-180],False,'linear')
assert [p['frame'] for p in c['poses']]==[0,6,12,17,18,22,26,30,36,43,52,60]
assert c['poses'][0]['bones']==c['poses'][-1]['bones']=={}
allowed={'leg_front_r','horse_neck','horse_head','rider_head','tail','cloak','mane'}
for p in c['poses']:
    assert set(p['bones'])<=allowed and all(abs(v['angle'])<=6 for v in p['bones'].values())
parts=json.loads((root/'Assets/Mutants/DreadCavalier/DreadCavalier_Rig.json').read_text())['parts']
assert parts['scythe']['parent']=='rider_hand_l' and parts['leg_front_r']['parent']=='horse_body'
rig=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+d['animation_files']['attack_terra']+'")' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
fx=(root/'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'if _cavalier and str(spec["gene"]) == "Terra":' in fx
assert '_cavalier_stampede(home, target, release, contact)' in fx
section=fx.split('func _cavalier_stampede(',1)[1].split('func _cavalier_impact(',1)[0]
assert 'age: float = _time - lerpf(release, contact, u)' in section and 'spectral hoof mark' in section
move=(root/'Scripts/Mutants/MoveChoreography.gd').read_text()
assert 'if delivery not in ["melee", "leap"]:\n\t\treturn home' in move and 'delivery in ["ground_wave", "leap"]' in move
director=(root/'Scripts/Mutants/AttackDirector.gd').read_text();assert 'and not contact_sent:' in director and 'contact_sent = true' in director
print('PASS: split Terra stampede, timed hoof marks and ground-wave/single-contact contract (static only)')
