#!/usr/bin/env python3
"""Static contracts only; engine and visual review remain necessary."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2];path='Assets/Mutants/SkeletonKing/SkeletonKing_Motion.json'
d=load_motion(root/path);old=json.loads(subprocess.check_output(['git','show','2b5e9f8:'+path],cwd=root))
for n,v in old['animations'].items():
    if n not in ('attack_terra','attack_mecha','hurt'): assert d['animations'][n]==v,n
for n in ('idle','flex','attack_umbra'):
    raw=subprocess.check_output(['git','show',f'2b5e9f8:Assets/Mutants/SkeletonKing/Animations/{n}.json'],cwd=root)
    assert d['animations'][n]==json.loads(raw),n
for k,v in old.items():
    if k not in ('animations','animation_files'): assert d[k]==v,k
c=d['animations']['attack_terra'];assert (c['frames'],c['fps'],c['release'],c['impact'],c['sustain_end'])==(60,24,18,30,34)
assert (c['gene'],c['delivery'],c['socket'],c['tip'],c['loop'],c['interpolation'],c['vfx_style'])==('Terra','ground_wave','staff',[-55,-230],False,'linear','king_crownfall_rupture')
assert [p['frame'] for p in c['poses']]==[0,6,12,17,18,22,27,30,34,40,48,54,60]
assert c['poses'][0]['bones']==c['poses'][-1]['bones']=={}
for p in c['poses']:
    assert set(p['bones'])<={'arm_l','head','cape','cape_r'} and all(abs(x['angle'])<=4 for x in p['bones'].values())
parts=json.loads((root/'Assets/Mutants/SkeletonKing/SkeletonKing_Rig.json').read_text())['parts']
assert parts['staff']['parent']=='hand_l' and parts['hand_l']['parent']=='arm_l' and parts['crown']['parent']=='head'
rig=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+d['animation_files']['attack_terra']+'")' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
fx=(root/'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'if _king and str(spec["gene"]) == "Terra":\n\t\t\t_king_faultline(home, target, release, contact)\n\t\t\tif str(spec.get("vfx_style", "")) == "king_crownfall_rupture":\n\t\t\t\t_king_crownfall(home, target, release, contact)' in fx
section=fx.split('func _king_crownfall(',1)[1].split('func _king_faultline(',1)[0]
assert 'age: float = _time - lerpf(release, contact, u)' in section and 'start.lerp(target, u)' in section
move=(root/'Scripts/Mutants/MoveChoreography.gd').read_text()
assert 'if delivery not in ["melee", "leap"]:\n\t\treturn home' in move and 'delivery in ["ground_wave", "leap"]' in move
director=(root/'Scripts/Mutants/AttackDirector.gd').read_text();assert 'and not contact_sent:' in director and 'contact_sent = true' in director
print('PASS: split Crownfall, timed clip-scoped fragments and ground-wave contact contract (static only)')
