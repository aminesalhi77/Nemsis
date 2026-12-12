#!/usr/bin/env python3
"""Prism art, motion and VFX contracts checked offline, not in Godot."""
import json
from pathlib import Path
from PIL import Image, ImageChops
from motion_files import load_motion

root = Path(__file__).resolve().parents[2]
base = root / 'Assets/Mutants/Prism'
rig = json.loads((base / 'Prism_Rig.json').read_text())
motion = load_motion(base / 'Prism_Motion.json')
parts = rig['parts']
master = Image.open(base / rig['master']).convert('RGBA')
assert master.size == tuple(rig['master_size']) == (600, 720)
assert master.getchannel('A').getextrema() == (0, 255)
assert {'head', 'shoulder_l', 'arm_l', 'arm_r', 'leg_l', 'leg_r', 'tail', 'torso'} <= set(parts)
assert len([name for name in parts if name.startswith('seam_')]) >= 7
assert set(motion['prism_parts']) == set(parts) and motion['prism_ambient'] and motion['prism_personality']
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
for name in ('idle', 'attack', 'attack_prism', 'hurt', 'defeat', 'flex'):
    spec = motion['animations'][name]
    frames = [pose['frame'] for pose in spec['poses']]
    assert frames == sorted(set(frames)) and frames[0] == 0 and frames[-1] == spec['frames'], name
    assert all(set(pose['bones']) <= set(parts) | {'root'} for pose in spec['poses'])
    if name.startswith('attack'):
        assert spec['gene'] == 'Prism' and spec['delivery'] == 'ranged'
        assert spec['socket'] in parts and 0 < spec['release'] < spec['impact'] <= spec['frames']
        assert spec['impact'] in frames
assert motion['animations']['idle']['loop'] and motion['animations']['flex']['personality']
breakup = motion['animations']['defeat']['breakup']
assert breakup['theme'] == 'prism' and breakup['pile'] and breakup['frame'] < motion['animations']['defeat']['frames']
code = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'PrismSystems.gd' in code and 'prism_parts' in code
for key in ('prism_clock', 'light_level', 'charge', 'hurt'):
    assert key in code and key in (root / 'Scripts/Shaders/PrismRefraction.gdshader').read_text()
composer = (root / 'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert all(key in composer for key in ('_prism_charge', '_prism_beam', '_prism_impact'))
debris = (root / 'Scripts/Mutants/RigDefeatDebris.gd').read_text()
assert '_theme == "prism"' in debris and 'piece.material = source.material' in debris
assert 'visual_key = "Prism"' in (root / 'Scenes/Dev/PrismStudio.tscn').read_text()
print('PASS: Prism cutout, hierarchy, motion, crystal breakup and VFX contracts (static only)')
