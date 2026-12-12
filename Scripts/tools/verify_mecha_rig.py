#!/usr/bin/env python3
"""Offline Mecha art, timing and presentation checks; not Godot validation."""
import json
from pathlib import Path
from PIL import Image, ImageChops
from motion_files import load_motion

root = Path(__file__).resolve().parents[2]
base = root / 'Assets/Mutants/Mecha'
rig = json.loads((base / 'Mecha_Rig.json').read_text())
motion = load_motion(base / 'Mecha_Motion.json')
parts = rig['parts']
master = Image.open(base / rig['master']).convert('RGBA')
assert master.size == tuple(rig['master_size']) == (740, 730)
assert master.getchannel('A').getextrema() == (0, 255)
assert {'head', 'gear_head', 'gear_shoulder', 'shoulder_l', 'arm_l', 'arm_r', 'fist_l', 'fist_r', 'leg_l', 'leg_r', 'torso'} <= set(parts)
assert parts['gear_head']['parent'] == 'head' and parts['gear_shoulder']['parent'] == 'shoulder_l'
assert len([name for name in parts if name.startswith('seam_')]) >= 8
assert set(motion['mecha_parts']) == set(parts) and motion['mecha_ambient'] and motion['mecha_personality']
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
for name in ('idle', 'attack', 'attack_mecha', 'hurt', 'defeat', 'flex'):
    spec = motion['animations'][name]
    frames = [pose['frame'] for pose in spec['poses']]
    assert frames == sorted(set(frames)) and frames[0] == 0 and frames[-1] == spec['frames'], name
    assert all(set(pose['bones']) <= set(parts) | {'root'} for pose in spec['poses'])
    if name.startswith('attack'):
        assert spec['gene'] == 'Mecha' and spec['delivery'] == 'melee'
        assert spec['socket'] in parts and 0 <= spec['travel_start'] < spec['impact'] <= spec['frames']
        assert spec['release'] == spec['impact'] and spec['impact'] in frames
assert motion['animations']['idle']['loop'] and motion['animations']['flex']['personality']
assert any(p['bones'].get('gear_head', {}).get('angle', 0) != 0 for p in motion['animations']['idle']['poses'])
breakup = motion['animations']['defeat']['breakup']
assert breakup['theme'] == 'mecha' and breakup['pile'] and breakup['frame'] < motion['animations']['defeat']['frames']
code = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'MechaSystems.gd' in code and 'mecha_parts' in code
for key in ('power_clock', 'power_level', 'charge', 'hurt'):
    assert key in code and key in (root / 'Scripts/Shaders/MechaPower.gdshader').read_text()
composer = (root / 'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert all(key in composer for key in ('_mecha_charge', '_mecha_drive', '_mecha_impact'))
debris = (root / 'Scripts/Mutants/RigDefeatDebris.gd').read_text()
assert '_theme in ["mecha", "prism"]' in debris and 'piece.material = source.material' in debris
assert 'visual_key = "Mecha"' in (root / 'Scenes/Dev/MechaStudio.tscn').read_text()
print('PASS: Mecha cutout, hierarchy, gear motion, shutdown and reactor VFX contracts (static only)')
