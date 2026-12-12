#!/usr/bin/env python3
"""Static-only checks; engine behavior and visual continuity require PC review."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2];path='Assets/Mutants/SkeletonKing/SkeletonKing_Motion.json'
d=load_motion(root/path);old=json.loads(subprocess.check_output(['git','show','f9ce874:'+path],cwd=root))
for n,v in old['animations'].items():
    if n not in ('attack_umbra','attack_terra','attack_mecha','hurt'): assert d['animations'][n]==v,n
for n in ('idle','flex'):
    raw=subprocess.check_output(['git','show',f'f9ce874:Assets/Mutants/SkeletonKing/Animations/{n}.json'],cwd=root)
    assert d['animations'][n]==json.loads(raw),n
for k,v in old.items():
    if k not in ('animations','animation_files'): assert d[k]==v,k
c=d['animations']['attack_umbra'];assert (c['frames'],c['fps'],c['release'],c['impact'],c['sustain_end'])==(60,24,18,30,34)
assert (c['gene'],c['delivery'],c['socket'],c['tip'],c['loop'],c['interpolation'],c['vfx_style'])==('Umbra','ranged','staff',[-55,-230],False,'linear','king_royal_eclipse')
assert [p['frame'] for p in c['poses']]==[0,6,12,17,18,22,27,30,34,40,48,54,60]
assert c['poses'][0]['bones']==c['poses'][-1]['bones']=={}
for p in c['poses']:
    assert set(p['bones'])<={'head','arm_r','cape','cape_r'} and all(abs(x['angle'])<=6 for x in p['bones'].values())
parts=json.loads((root/'Assets/Mutants/SkeletonKing/SkeletonKing_Rig.json').read_text())['parts']
assert parts['staff']['parent']=='hand_l' and parts['hand_l']['parent']=='arm_l' and parts['crown']['parent']=='head'
rig=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+d['animation_files']['attack_umbra']+'")' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
fx=(root/'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'if _king and str(spec.get("vfx_style", "")) == "king_royal_eclipse" and seconds >= release:' in fx
assert '_king_royal_seal(context["feet"], seconds - release)' in fx
assert 'if str(spec.get("vfx_style", "")) == "king_royal_eclipse":\n\t\t\t\t\t_king_royal_fragments' in fx
assert 'vfx_style' not in d['animations']['attack']
assert '"feet": to_local(actor.global_position)' in (root/'Scripts/Mutants/AttackVFX.gd').read_text()
move=(root/'Scripts/Mutants/MoveChoreography.gd').read_text();assert 'if delivery not in ["melee", "leap"]:\n\t\treturn home' in move
director=(root/'Scripts/Mutants/AttackDirector.gd').read_text();assert 'and not contact_sent:' in director and 'contact_sent = true' in director
print('PASS: split Royal Eclipse, clip-scoped VFX, preserved fallback and ranged contact contract (static only)')
