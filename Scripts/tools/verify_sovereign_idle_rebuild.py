#!/usr/bin/env python3
"""Offline structural/alpha audits; this does not execute or render Godot."""
import json
import subprocess
from pathlib import Path
from PIL import Image
from motion_files import load_motion
root = Path(__file__).resolve().parents[2]
base = root / 'Assets/Mutants/CrystallineSovereign'
manifest = base / 'Sovereign_Motion.json'
current = load_motion(manifest)
previous = json.loads(subprocess.check_output(['git','show','origin/main:Assets/Mutants/CrystallineSovereign/Sovereign_Motion.json'],cwd=root))
rig = json.loads((base/'Sovereign_Rig.json').read_text())
clip = current['animations']['idle']
assert (clip['frames'],clip['fps'],clip['loop']) == (96,16,True)
assert [p['frame'] for p in clip['poses']] == [0,12,24,36,48,60,72,84,96]
assert clip['poses'][0]['bones'] == clip['poses'][-1]['bones'] == {}
assert all(set(p['bones']) <= set(rig['parts']) for p in clip['poses'])
assert all(not ({'root','hip','thigh_l','thigh_r','shin_l','shin_r','boot_l','boot_r','sword'} & set(p['bones'])) for p in clip['poses'])
assert rig['parts']['sword']['parent'] == 'hand_l'
assert all(abs(ch.get('angle',0)) <= 4 for p in clip['poses'] for ch in p['bones'].values())
for name, spec in previous['animations'].items():
    if name not in {'idle', 'flex', 'attack_prism', 'attack_umbra', 'attack_aether', 'attack_terra', 'hurt'}: assert current['animations'][name] == spec, name
for key in previous:
    if key != 'animations': assert current[key] == previous[key], key
uri = current['animation_files']['idle']
assert uri == 'res://Assets/Mutants/CrystallineSovereign/Animations/idle.json'
loader = (root/'Scripts/Mutants/MutantRig.gd').read_text()
assert f'preload("{uri}")' in loader
assert 'settings.get("sovereign_idle_aura", false)' in loader
assert '_sovereign_idle_aura.call("sample", state, elapsed)' in loader
fx = (root/'Scripts/Mutants/SovereignIdleAura.gd').read_text()
assert 'visible = animation_state == "idle"' in fx
parts = rig['parts']
images = {name: Image.open(base / part['image']).convert('RGBA').getchannel('A') for name,part in parts.items()}
def alpha(name,x,y):
    part = parts[name]; origin = [part['joint_in_master'][i]-part['pivot'][i] for i in (0,1)]
    x -= origin[0]; y -= origin[1]; image = images[name]
    return image.getpixel((x,y)) if 0 <= x < image.width and 0 <= y < image.height else 0
warnings=[]
for name in ('head','shoulder_l','upper_arm_l','forearm_l','hand_l','sword','tail_base','tail_tip'):
    p=parts[name]; parent=p['parent'];x,y=p['joint_in_master']
    overlap=sum(alpha(name,px,py)>96 and alpha(parent,px,py)>96 for py in range(y-30,y+31) for px in range(x-30,x+31))
    if overlap == 0: warnings.append(name)
print('PASS: separate idle, stable leg tracks, sword hierarchy, scoped aura and unchanged legacy attack/taunt clips (static only)')
print('WARN: no alpha overlap near pivot for:', ', '.join(warnings) or 'none')
print('NOTE: this is not evidence of in-motion joint continuity or visual quality.')
