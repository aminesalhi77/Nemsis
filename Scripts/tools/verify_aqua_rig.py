#!/usr/bin/env python3
"""Offline Aqua asset and animation contract checks; not a Godot runtime test."""
import json
from pathlib import Path
from PIL import Image, ImageChops
from motion_files import load_motion

ROOT = Path(__file__).resolve().parents[2]
BASE = ROOT / 'Assets/Mutants/Aqua'
rig = json.loads((BASE / 'Aqua_Rig.json').read_text())
motion = load_motion(BASE / 'Aqua_Motion.json')
parts = rig['parts']
master = Image.open(BASE / rig['master']).convert('RGBA')
assert master.size == tuple(rig['master_size']) == (890, 940)
assert master.getchannel('A').getextrema() == (0, 255)
assert {'head', 'gill_l', 'gill_r', 'arm_l', 'arm_r', 'leg_l', 'leg_r', 'tail', 'torso', 'orb'} <= set(parts)
assert parts['gill_l']['parent'] == parts['gill_r']['parent'] == 'head'
assert parts['orb']['parent'] == 'arm_l'
assert set(motion['water_parts']) == set(parts) and motion['aqua_ambient']
assert motion['native_faces_left']
reconstructed = Image.new('RGBA', master.size)
for name, part in sorted(parts.items(), key=lambda x: x[1]['z']):
    parent, visited = part['parent'], {name}
    while parent != 'root':
        assert parent in parts and parent not in visited, (name, parent)
        visited.add(parent)
        parent = parts[parent]['parent']
    image = Image.open(BASE / part['image']).convert('RGBA')
    assert image.size == tuple(part['size']), name
    origin = tuple(int(j - pivot) for j, pivot in zip(part['joint_in_master'], part['pivot']))
    reconstructed.alpha_composite(image, origin)
assert ImageChops.difference(master.getchannel('A'), reconstructed.getchannel('A')).getbbox() is None
for name in ('idle', 'attack', 'attack_aqua', 'hurt', 'defeat', 'flex'):
    spec = motion['animations'][name]
    frames = [pose['frame'] for pose in spec['poses']]
    assert frames == sorted(set(frames)) and frames[0] == 0 and frames[-1] == spec['frames'], name
    for pose in spec['poses']:
        assert set(pose['bones']) <= set(parts) | {'root'}, name
    if name.startswith('attack'):
        assert spec['gene'] == 'Aqua' and spec['delivery'] == 'ranged'
        assert spec['socket'] in parts and 0 < spec['release'] < spec['impact'] <= spec['frames']
        assert spec['impact'] in frames
assert motion['animations']['idle']['loop'] and not motion['animations']['flex']['loop']
assert motion['animations']['flex']['personality']
assert any(p['bones'].get('orb', {}).get('move', [0, 0])[1] <= -90 for p in motion['animations']['flex']['poses'])
code = (ROOT / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'AquaAmbient.gd' in code and 'water_parts' in code and 'water_clock' in code
assert 'dissolve' in (ROOT / 'Scripts/Shaders/AquaWater.gdshader').read_text()
composer = (ROOT / 'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert all(key in composer for key in ('_aqua_charge', '_aqua_surge', '_aqua_impact'))
assert 'visual_key = "Aqua"' in (ROOT / 'Scenes/Dev/AquaStudio.tscn').read_text()
print('PASS: Aqua cutout, hierarchy, motions, water effects and preview (static only)')
