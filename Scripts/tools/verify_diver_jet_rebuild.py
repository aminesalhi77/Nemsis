#!/usr/bin/env python3
"""Static-only checks; engine and visual review remain necessary."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2];path='Assets/Mutants/AbyssalDiver/AbyssalDiver_Motion.json'
d=load_motion(root/path);old=json.loads(subprocess.check_output(['git','show','75301ad:'+path],cwd=root))
for n,v in old['animations'].items():
    if n not in ('attack_aqua','attack_mecha','attack_umbra','hurt'): assert d['animations'][n]==v,n
for n in ('idle','flex'):
    raw=subprocess.check_output(['git','show',f'75301ad:Assets/Mutants/AbyssalDiver/Animations/{n}.json'],cwd=root)
    assert d['animations'][n]==json.loads(raw),n
for k,v in old.items():
    if k not in ('animations','animation_files'): assert d[k]==v,k
c=d['animations']['attack_aqua'];assert (c['frames'],c['fps'],c['release'],c['impact'],c['sustain_end'])==(60,24,18,30,34)
assert (c['gene'],c['delivery'],c['socket'],c['tip'],c['loop'],c['interpolation'],c['vfx_style'])==('Aqua','ranged','claw_r',[50,15],False,'linear','diver_pressure_jet')
assert [p['frame'] for p in c['poses']]==[0,6,12,17,18,22,27,30,34,40,48,54,60]
assert c['poses'][0]['bones']==c['poses'][-1]['bones']=={}
for p in c['poses']:
    assert set(p['bones'])<={'head','arm_l','arm_r'} and all(abs(x['angle'])<=7 for x in p['bones'].values())
parts=json.loads((root/'Assets/Mutants/AbyssalDiver/AbyssalDiver_Rig.json').read_text())['parts']
assert parts['claw_r']['parent']=='arm_r' and parts['arm_r']['parent']=='shoulder_r' and parts['head']['parent']=='torso'
rig=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+d['animation_files']['attack_aqua']+'")' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
fx=(root/'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'if _diver and str(spec.get("vfx_style", "")) == "diver_pressure_jet" and seconds >= release:' in fx
assert '_diver_pressure_floor(context["feet"], seconds - release)' in fx
assert 'if str(spec.get("vfx_style", "")) == "diver_pressure_jet":\n\t\t\t\t\t\t_diver_pressure_bubbles' in fx
assert 'vfx_style' not in d['animations']['attack']
assert '"feet": to_local(actor.global_position)' in (root/'Scripts/Mutants/AttackVFX.gd').read_text()
move=(root/'Scripts/Mutants/MoveChoreography.gd').read_text();assert 'if delivery not in ["melee", "leap"]:\n\t\treturn home' in move
director=(root/'Scripts/Mutants/AttackDirector.gd').read_text();assert 'and not contact_sent:' in director and 'contact_sent = true' in director
print('PASS: split diver jet, scoped pressure effects, preserved fallback and ranged contact contract (static only)')
