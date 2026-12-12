#!/usr/bin/env python3
"""Offline static scope checks; no Godot execution or visual approval."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2]
path='Assets/Mutants/CrowReactor/CrowReactor_Motion.json'
cur=load_motion(root/path)
old=json.loads(subprocess.check_output(['git','show','84d3df6:'+path],cwd=root))
for n,v in old['animations'].items():
    if n not in ('idle', 'flex', 'flex_spark', 'attack_mecha', 'attack_umbra', 'attack_pyro', 'hurt'): assert cur['animations'][n]==v,n
for key in old:
    if key!='animations': assert cur[key]==old[key],key
clip=cur['animations']['idle']
assert (clip['frames'],clip['fps'],clip['loop'],clip['interpolation'])==(288,24,True,'linear')
assert [p['frame'] for p in clip['poses']]==list(range(0,289,12))
assert clip['poses'][0]['bones']==clip['poses'][-1]['bones']
rig=json.loads((root/'Assets/Mutants/CrowReactor/CrowReactor_Rig.json').read_text())['parts']
for p in clip['poses']:
    assert set(p['bones'])<=set(rig)
    assert not set(p['bones']) & {'root','leg_l','leg_r'}
    assert all(abs(v['angle'])<=8 for v in p['bones'].values())
assert max(p['bones']['pack']['angle'] for p in clip['poses'])==8
uri=cur['animation_files']['idle'];s=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+uri+'")' in s and 'crow_single_surface' in s
assert '_crow_idle_field.call("sample", state, elapsed)' in s
assert 'elapsed if state == "idle" and str(effect.get("mode")) == "vent" else _flame_clock' in s
assert '"idle" if state == "defeat" else state' in s
fx=(root/'Scripts/Mutants/CrowIdleField.gd').read_text()
assert 'visible = animation_state == "idle"' in fx and '12.0' in fx
assert 'smoothstep(6.85, 7.35, t)' in (root/'Scripts/Mutants/CrowReactorIdle.gd').read_text()
print('PASS: split Crow idle, unchanged remaining inline clips, surface/vent/field routing (static only)')
