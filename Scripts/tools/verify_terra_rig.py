#!/usr/bin/env python3
"""Offline Terra animation/asset contracts. Does not run the Godot engine."""
import json
from pathlib import Path
from PIL import Image, ImageChops
from motion_files import load_motion

root = Path(__file__).resolve().parents[2]
base = root / 'Assets/Mutants/Terra'
rig = json.loads((base / 'Terra_Rig.json').read_text())
motion = load_motion(base / 'Terra_Motion.json')
parts = rig['parts']
master = Image.open(base / rig['master']).convert('RGBA')
assert master.size == tuple(rig['master_size']) == (990, 755)
assert master.getchannel('A').getextrema() == (0, 255)
assert {'head', 'shoulder_l', 'shoulder_r', 'arm_l', 'arm_r', 'fist_l', 'fist_r', 'leg_l', 'leg_r', 'tail', 'torso'} <= set(parts)
assert len([name for name in parts if name.startswith('seam_')]) >= 8
reconstructed = Image.new('RGBA', master.size)
for name, part in sorted(parts.items(), key=lambda x: x[1]['z']):
    parent, visited = part['parent'], {name}
    while parent != 'root':
        assert parent in parts and parent not in visited, (name, parent)
        visited.add(parent)
        parent = parts[parent]['parent']
    image = Image.open(base / part['image']).convert('RGBA')
    assert image.size == tuple(part['size'])
    origin = tuple(int(j - pivot) for j, pivot in zip(part['joint_in_master'], part['pivot']))
    reconstructed.alpha_composite(image, origin)
assert ImageChops.difference(master.getchannel('A'), reconstructed.getchannel('A')).getbbox() is None
for name in ('idle', 'attack', 'attack_terra', 'hurt', 'defeat', 'flex'):
    spec = motion['animations'][name]
    frames = [pose['frame'] for pose in spec['poses']]
    assert frames == sorted(set(frames)) and frames[0] == 0 and frames[-1] == spec['frames'], name
    assert all(set(pose['bones']) <= set(parts) | {'root'} for pose in spec['poses'])
    if name.startswith('attack'):
        assert spec['gene'] == 'Terra' and spec['delivery'] == 'ground_wave'
        assert spec['socket'] in parts and 0 < spec['release'] < spec['impact'] <= spec['frames']
        assert spec['impact'] in frames
assert motion['animations']['idle']['loop'] and motion['animations']['flex']['personality']
breakup = motion['animations']['defeat']['breakup']
assert breakup['theme'] == 'terra' and breakup['pile'] and breakup['frame'] < motion['animations']['defeat']['frames']
assert motion['terra_ambient'] and motion['terra_personality']
code = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'TerraAmbient.gd' in code and 'TerraPebble.gd' in code
assert '_theme == "terra"' in (root / 'Scripts/Mutants/RigDefeatDebris.gd').read_text()
composer = (root / 'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert '_terra_faultline' in composer and '_terra_impact' in composer
assert 'visual_key = "Terra"' in (root / 'Scenes/Dev/TerraStudio.tscn').read_text()
print('PASS: Terra cutout, hierarchy, authored motion and stone VFX contracts (static only)')
