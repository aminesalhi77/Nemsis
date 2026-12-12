#!/usr/bin/env python3
"""Offline checks only; not animation/visual verification."""
import json, subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2]
path=root/'Assets/Mutants/CrystallineSovereign/Sovereign_Motion.json'
cur=load_motion(path)
prior=json.loads(subprocess.check_output(['git','show','c09121d:Assets/Mutants/CrystallineSovereign/Sovereign_Motion.json'],cwd=root))
for key,value in prior['animations'].items():
    if key not in ('flex', 'attack_prism', 'attack_umbra', 'attack_aether', 'attack_terra', 'hurt'): assert cur['animations'][key]==value,key
idle=json.loads((root/'Assets/Mutants/CrystallineSovereign/Animations/idle.json').read_text())
assert cur['animations']['idle']==idle
clip=cur['animations']['flex']
assert (clip['frames'],clip['fps'],clip['loop'],clip['personality'])==(72,24,False,True)
assert clip['variants']==['flex']
assert [p['frame'] for p in clip['poses']]==[0,8,17,27,34,43,52,62,72]
assert clip['poses'][0]['bones']==clip['poses'][-1]['bones']=={}
for p in clip['poses']:
    assert not set(p['bones']) & {'root','hip','thigh_l','thigh_r','shin_l','shin_r','boot_l','boot_r','sword'}
    for name in ('tail_base','tail_tip'):
        assert abs(p['bones'].get(name,{}).get('angle',0))<=4
rig=json.loads((path.parent/'Sovereign_Rig.json').read_text())
assert rig['parts']['sword']['parent']=='hand_l'
uri=cur['animation_files']['flex']
loader=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert f'preload("{uri}")' in loader
assert '_sovereign_flex_aura.call("sample", state, personality_motion, elapsed)' in loader
fx=(root/'Scripts/Mutants/SovereignFlexAura.gd').read_text()
assert 'animation_state == "flex" and clip == "flex"' in fx
assert 'visible = _strength > 0.001' in fx
assert 'smoothstep(0.45, 1.12, elapsed)' in fx and 'smoothstep(1.85, 2.75, elapsed)' in fx
print('PASS: one registered flex, planted tracks, preserved other clips, state-gated VFX (static only)')
