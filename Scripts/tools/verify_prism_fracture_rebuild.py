#!/usr/bin/env python3
"""Static-only guard; runtime and visual review remain necessary."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2];path='Assets/Mutants/Prism/Prism_Motion.json'
d=load_motion(root/path);old=json.loads(subprocess.check_output(['git','show','83be577:'+path],cwd=root))
for n,v in old['animations'].items():
    if n not in ('attack_prism','hurt'): assert d['animations'][n]==v,n
for n in ('idle','flex'):
    raw=subprocess.check_output(['git','show',f'83be577:Assets/Mutants/Prism/Animations/{n}.json'],cwd=root)
    assert d['animations'][n]==json.loads(raw),n
for k,v in old.items():
    if k not in ('animations','animation_files'): assert d[k]==v,k
c=d['animations']['attack_prism'];assert (c['frames'],c['fps'],c['release'],c['impact'],c['sustain_end'])==(56,24,17,28,33)
assert (c['gene'],c['delivery'],c['socket'],c['tip'],c['loop'],c['interpolation'],c['vfx_style'])==('Prism','ranged','torso',[40,-15],False,'linear','prism_spectrum_fracture')
assert [p['frame'] for p in c['poses']]==[0,6,12,16,17,21,25,28,33,40,48,52,56]
assert c['poses'][0]['bones']==c['poses'][-1]['bones']=={}
for p in c['poses']:
    assert set(p['bones'])<={'head','arm_l','arm_r','tail'} and all(abs(x['angle'])<=6 for x in p['bones'].values())
parts=json.loads((root/'Assets/Mutants/Prism/Prism_Rig.json').read_text())['parts']
assert parts['head']['parent']=='torso' and parts['arm_l']['parent']=='torso' and parts['arm_r']['parent']=='torso' and parts['tail']['parent']=='root'
rig=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+d['animation_files']['attack_prism']+'")' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
fx=(root/'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'if _prism and str(spec.get("vfx_style", "")) == "prism_spectrum_fracture" and seconds >= release:' in fx
assert '_prism_fracture_floor(context["feet"], seconds - release)' in fx
assert 'if str(spec.get("vfx_style", "")) == "prism_spectrum_fracture":\n\t\t\t\t\t_prism_fracture_shards' in fx
assert 'vfx_style' not in d['animations']['attack']
assert '"feet": to_local(actor.global_position)' in (root/'Scripts/Mutants/AttackVFX.gd').read_text()
move=(root/'Scripts/Mutants/MoveChoreography.gd').read_text();assert 'if delivery not in ["melee", "leap"]:\n\t\treturn home' in move
director=(root/'Scripts/Mutants/AttackDirector.gd').read_text();assert 'and not contact_sent:' in director and 'contact_sent = true' in director
print('PASS: split Spectrum Fracture, scoped shards, preserved fallback and ranged contact contract (static only)')
