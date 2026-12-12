#!/usr/bin/env python3
"""Aether source, rig, timelines and presentation contracts, offline only."""
import json
from pathlib import Path
from PIL import Image, ImageChops
from motion_files import load_motion

root = Path(__file__).resolve().parents[2]
base = root / 'Assets/Mutants/Aether'
rig = json.loads((base / 'Aether_Rig.json').read_text())
motion = load_motion(base / 'Aether_Motion.json')
parts = rig['parts']
master = Image.open(base / rig['master']).convert('RGBA')
assert master.size == tuple(rig['master_size']) == (680, 743)
assert master.getchannel('A').getextrema() == (0, 255)
assert {'head', 'hair', 'scarf', 'arm_l', 'arm_r', 'leg_l', 'leg_r', 'tail', 'torso'} <= set(parts)
assert parts['hair']['parent'] == 'head' and parts['scarf']['parent'] == 'torso'
assert len([name for name in parts if name.startswith('seam_')]) >= 8
assert set(motion['aether_parts']) == set(parts) and motion['aether_ambient']
reconstructed = Image.new('RGBA', master.size)
for name, part in sorted(parts.items(), key=lambda x: x[1]['z']):
    parent, seen = part['parent'], {name}
    while parent != 'root':
        assert parent in parts and parent not in seen, (name, parent)
        seen.add(parent)
        parent = parts[parent]['parent']
    image = Image.open(base / part['image']).convert('RGBA')
    assert image.size == tuple(part['size'])
    origin = tuple(int(j - pivot) for j, pivot in zip(part['joint_in_master'], part['pivot']))
    reconstructed.alpha_composite(image, origin)
assert ImageChops.difference(master.getchannel('A'), reconstructed.getchannel('A')).getbbox() is None
for name in ('idle', 'attack', 'attack_aether', 'hurt', 'defeat', 'flex'):
    spec = motion['animations'][name]
    frames = [pose['frame'] for pose in spec['poses']]
    assert frames == sorted(set(frames)) and frames[0] == 0 and frames[-1] == spec['frames'], name
    assert all(set(pose['bones']) <= set(parts) | {'root'} for pose in spec['poses'])
    if name.startswith('attack'):
        assert spec['gene'] == 'Aether' and spec['delivery'] == 'ranged'
        assert spec['socket'] in parts and 0 < spec['release'] < spec['impact'] <= spec['frames']
        assert spec['impact'] in frames
assert motion['animations']['idle']['loop'] and motion['animations']['flex']['personality']
assert motion['animations']['flex']['frames'] == 120
code = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'AetherWisps.gd' in code and 'aether_parts' in code
for key in ('aether_clock', 'fade_out', 'surge', 'hurt'):
    assert key in code and key in (root / 'Scripts/Shaders/AetherGlow.gdshader').read_text()
composer = (root / 'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert all(key in composer for key in ('_aether_charge', '_aether_gale', '_aether_impact'))
assert 'visual_key = "Aether"' in (root / 'Scenes/Dev/AetherStudio.tscn').read_text()
print('PASS: Aether cutout, hierarchy, motion, glow, wisps and VFX contracts (static only)')
