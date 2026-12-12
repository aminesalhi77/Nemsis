#!/usr/bin/env python3
"""Static-only checks; runtime and visual review remain necessary."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2];path='Assets/Mutants/Gravebound/Gravebound_Motion.json'
d=load_motion(root/path);old=json.loads(subprocess.check_output(['git','show','ada967e:'+path],cwd=root))
for n,v in old['animations'].items():
    if n not in ('attack_terra','hurt'): assert d['animations'][n]==v,n
for n in ('idle','flex','attack_umbra'):
    raw=subprocess.check_output(['git','show',f'ada967e:Assets/Mutants/Gravebound/Animations/{n}.json'],cwd=root)
    assert d['animations'][n]==json.loads(raw),n
for k,v in old.items():
    if k not in ('animations','animation_files'): assert d[k]==v,k
c=d['animations']['attack_terra'];assert (c['frames'],c['fps'],c['release'],c['impact'],c['sustain_end'])==(60,24,18,30,34)
assert (c['gene'],c['delivery'],c['socket'],c['tip'],c['loop'],c['interpolation'],c['vfx_style'])==('Terra','ground_wave','claw_l',[-35,25],False,'linear','grave_tombstone_tremor')
assert [p['frame'] for p in c['poses']]==[0,6,12,17,18,22,27,30,34,40,48,54,60]
assert c['poses'][0]['bones']==c['poses'][-1]['bones']=={}
for p in c['poses']:
    assert set(p['bones'])<={'arm_l','head','tail'} and all(abs(x['angle'])<=6 for x in p['bones'].values())
parts=json.loads((root/'Assets/Mutants/Gravebound/Gravebound_Rig.json').read_text())['parts']
assert parts['gravestone']['parent']=='shoulder_l' and parts['claw_l']['parent']=='arm_l' and parts['arm_l']['parent']=='shoulder_l'
rig=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+d['animation_files']['attack_terra']+'")' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
fx=(root/'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'if _grave and str(spec["gene"]) == "Terra":\n\t\t\t_grave_faultline(home, target, release, contact)\n\t\t\tif str(spec.get("vfx_style", "")) == "grave_tombstone_tremor":\n\t\t\t\t_grave_tombstones(home, target, release, contact)' in fx
section=fx.split('func _grave_tombstones(',1)[1].split('func _grave_faultline(',1)[0]
assert 'age: float = _time - lerpf(release, contact, u)' in section and 'start.lerp(target, u)' in section
move=(root/'Scripts/Mutants/MoveChoreography.gd').read_text()
assert 'if delivery not in ["melee", "leap"]:\n\t\treturn home' in move and 'delivery in ["ground_wave", "leap"]' in move
director=(root/'Scripts/Mutants/AttackDirector.gd').read_text();assert 'and not contact_sent:' in director and 'contact_sent = true' in director
print('PASS: split Tombstone Tremor, timed scoped markers and ground-wave contact contract (static only)')
