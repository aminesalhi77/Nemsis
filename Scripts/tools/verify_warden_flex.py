#!/usr/bin/env python3
"""Offline static checks only; no Godot runtime or visual approval."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2]
path='Assets/Mutants/WolfskinWarden/WolfskinWarden_Motion.json'
cur=load_motion(root/path)
base=json.loads(subprocess.check_output(['git','show','fe6708c:'+path],cwd=root))
for n,spec in base['animations'].items():
    if n not in ('flex', 'attack_terra', 'attack_umbra', 'attack_aether', 'hurt'): assert cur['animations'][n]==spec,n
prior_idle=json.loads(subprocess.check_output(['git','show','fe6708c:Assets/Mutants/WolfskinWarden/Animations/idle.json'],cwd=root))
assert cur['animations']['idle']==prior_idle
clip=cur['animations']['flex']
assert (clip['frames'],clip['fps'],clip['loop'],clip['personality'],clip['interpolation'])==(72,24,False,True,'linear')
assert [p['frame'] for p in clip['poses']]==[0,8,16,24,34,44,54,64,72]
assert clip['poses'][0]['bones']==clip['poses'][-1]['bones']=={}
parts=json.loads((root/'Assets/Mutants/WolfskinWarden/WolfskinWarden_Rig.json').read_text())['parts']
assert parts['sword']['parent']=='hand_l' and parts['wolf_cowl']['parent']=='head' and parts['pelt']['parent']=='torso'
for p in clip['poses']:
    assert set(p['bones'])<=set(parts)
    assert not set(p['bones']) & {'root','hip','thigh_l','thigh_r','shin_l','shin_r','boot_l','boot_r','sword','wolf_cowl'}
    assert abs(p['bones'].get('head',{}).get('angle',0))<=6
    assert abs(p['bones'].get('pelt',{}).get('angle',0))<=2
uri=cur['animation_files']['flex'];s=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+uri+'")' in s and 'settings.get("warden_idle_mist", false)' in s
assert '_warden_flex_spirit.call("sample", state, elapsed)' in s
fx=(root/'Scripts/Mutants/WardenFlexSpirit.gd').read_text()
assert 'animation_state == "flex"' in fx and 'visible = _strength > 0.001' in fx
assert 'smoothstep(0.35, 1.0, _time)' in fx and 'smoothstep(1.55, 2.55, _time)' in fx
print('PASS: split Warden flex, hierarchy, planted leg tracks, scoped field and other clips unchanged (static only)')
