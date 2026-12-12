#!/usr/bin/env python3
"""Static checks only; runtime and visuals need PC review."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2];path='Assets/Mutants/AbyssalDiver/AbyssalDiver_Motion.json'
d=load_motion(root/path);old=json.loads(subprocess.check_output(['git','show','ede5357:'+path],cwd=root))
for n,v in old['animations'].items():
    if n not in ('attack_mecha','attack_umbra','hurt'): assert d['animations'][n]==v,n
for n in ('idle','flex','attack_aqua'):
    raw=subprocess.check_output(['git','show',f'ede5357:Assets/Mutants/AbyssalDiver/Animations/{n}.json'],cwd=root)
    assert d['animations'][n]==json.loads(raw),n
for k,v in old.items():
    if k not in ('animations','animation_files'): assert d[k]==v,k
c=d['animations']['attack_mecha'];assert (c['frames'],c['fps'],c['release'],c['impact'],c['travel_start'],c['recover'],c['trail_start'],c['trail_end'])==(60,24,18,30,11,39,15,34)
assert (c['gene'],c['delivery'],c['socket'],c['tip'],c['loop'],c['interpolation'],c['vfx_style'])==('Mecha','melee','claw_r',[50,15],False,'linear','diver_piston_breaker')
assert [p['frame'] for p in c['poses']]==[0,8,11,15,18,24,30,34,39,46,53,60]
assert c['poses'][0]['bones']==c['poses'][-1]['bones']=={}
for p in c['poses']:
    assert set(p['bones'])<={'head','arm_l','arm_r'} and all(abs(x['angle'])<=7 for x in p['bones'].values())
parts=json.loads((root/'Assets/Mutants/AbyssalDiver/AbyssalDiver_Rig.json').read_text())['parts']
assert parts['claw_r']['parent']=='arm_r' and parts['arm_r']['parent']=='shoulder_r' and parts['head']['parent']=='torso'
rig=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+d['animation_files']['attack_mecha']+'")' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
fx=(root/'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'if _diver and str(spec.get("vfx_style", "")) == "diver_piston_breaker":' in fx
assert '_diver_piston_launch(home, seconds - float(spec["travel_start"]) / fps)' in fx and '_diver_piston_arcs(muzzle, direction, frame)' in fx
assert 'var muzzle: Vector2 = _socket.call(seconds, tip)' in fx
move=(root/'Scripts/Mutants/MoveChoreography.gd').read_text()
assert 'destination: Vector2 = target - offset' in move and 'advance * advance * advance' in move and 'home, retreat' in move
director=(root/'Scripts/Mutants/AttackDirector.gd').read_text()
assert 'and not contact_sent:' in director and 'contact_sent = true' in director and 'slot.global_position = home' in director
print('PASS: split diver piston, scoped claw arcs, preserved clips and melee contact contract (static only)')
