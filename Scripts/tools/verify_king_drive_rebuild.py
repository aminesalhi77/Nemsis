#!/usr/bin/env python3
"""Static checks only; runtime and visual continuity require PC review."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2];path='Assets/Mutants/SkeletonKing/SkeletonKing_Motion.json'
d=load_motion(root/path);old=json.loads(subprocess.check_output(['git','show','f71c3f4:'+path],cwd=root))
for n,v in old['animations'].items():
    if n not in ('attack_mecha','hurt'): assert d['animations'][n]==v,n
for n in ('idle','flex','attack_umbra','attack_terra'):
    raw=subprocess.check_output(['git','show',f'f71c3f4:Assets/Mutants/SkeletonKing/Animations/{n}.json'],cwd=root)
    assert d['animations'][n]==json.loads(raw),n
for k,v in old.items():
    if k not in ('animations','animation_files'): assert d[k]==v,k
c=d['animations']['attack_mecha'];assert (c['frames'],c['fps'],c['release'],c['impact'],c['travel_start'],c['recover'],c['trail_start'],c['trail_end'])==(60,24,18,30,11,39,15,34)
assert (c['gene'],c['delivery'],c['socket'],c['tip'],c['loop'],c['interpolation'],c['vfx_style'])==('Mecha','melee','staff',[-55,-230],False,'linear','king_sovereign_drive')
assert [p['frame'] for p in c['poses']]==[0,8,11,15,18,24,30,34,39,46,53,60]
assert c['poses'][0]['bones']==c['poses'][-1]['bones']=={}
for p in c['poses']:
    assert set(p['bones'])<={'arm_l','head','cape','cape_r'} and all(abs(x['angle'])<=5 for x in p['bones'].values())
parts=json.loads((root/'Assets/Mutants/SkeletonKing/SkeletonKing_Rig.json').read_text())['parts']
assert parts['staff']['parent']=='hand_l' and parts['hand_l']['parent']=='arm_l' and parts['crown']['parent']=='head'
rig=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+d['animation_files']['attack_mecha']+'")' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
fx=(root/'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'if _king and str(spec.get("vfx_style", "")) == "king_sovereign_drive":' in fx
assert '_king_drive_launch(home, seconds - float(spec["travel_start"]) / fps)' in fx and '_king_drive_arcs(muzzle, direction, frame)' in fx
assert 'var muzzle: Vector2 = _socket.call(seconds, tip)' in fx
move=(root/'Scripts/Mutants/MoveChoreography.gd').read_text()
assert 'destination: Vector2 = target - offset' in move and 'advance * advance * advance' in move and 'home, retreat' in move
director=(root/'Scripts/Mutants/AttackDirector.gd').read_text()
assert 'and not contact_sent:' in director and 'contact_sent = true' in director and 'slot.global_position = home' in director
print('PASS: split Sovereign Drive, scoped staff arcs, preserved clips and melee contact contract (static only)')
