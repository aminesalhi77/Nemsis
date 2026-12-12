#!/usr/bin/env python3
"""Gravebound art, motion and VFX contracts checked offline, not in Godot."""
import json
from pathlib import Path
from PIL import Image, ImageChops
from motion_files import load_motion

root = Path(__file__).resolve().parents[2]
base = root / 'Assets/Mutants/Gravebound'
rig = json.loads((base / 'Gravebound_Rig.json').read_text())
motion = load_motion(base / 'Gravebound_Motion.json')
parts = rig['parts']
master = Image.open(base / rig['master']).convert('RGBA')
assert master.size == tuple(rig['master_size']) == (850, 950)
assert master.getchannel('A').getextrema() == (0, 255)
assert {'head', 'shoulder_l', 'arm_l', 'arm_r', 'leg_l', 'leg_r', 'tail', 'torso'} <= set(parts)
assert len([name for name in parts if name.startswith('seam_')]) >= 7
assert set(motion['grave_parts']) == set(parts) and motion['grave_ambient']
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
for name in ('idle', 'attack', 'attack_umbra', 'attack_terra', 'hurt', 'defeat', 'flex'):
    spec = motion['animations'][name]
    frames = [pose['frame'] for pose in spec['poses']]
    assert frames == sorted(set(frames)) and frames[0] == 0 and frames[-1] == spec['frames'], name
    assert all(set(pose['bones']) <= set(parts) | {'root'} for pose in spec['poses'])
    if name.startswith('attack'):
        assert (spec['gene'], spec['delivery']) == (('Terra', 'ground_wave') if name == 'attack_terra' else ('Umbra', 'ranged'))
        assert spec['socket'] in parts and 0 < spec['release'] < spec['impact'] <= spec['frames']
        assert spec['impact'] in frames
assert motion['animations']['idle']['loop'] and motion['animations']['flex']['personality']
breakup = motion['animations']['defeat']['breakup']
assert breakup['theme'] == 'grave' and breakup['pile'] and breakup['frame'] < motion['animations']['defeat']['frames']
code = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'PrismSystems.gd' in code and 'grave_parts' in code
for key in ('grave_clock', 'grave_power', 'charge', 'hurt'):
    assert key in code and key in (root / 'Scripts/Shaders/GraveboundGlow.gdshader').read_text()
composer = (root / 'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert all(key in composer for key in ('_grave_charge', '_grave_surge', '_grave_umbra_impact', '_grave_faultline', '_grave_terra_impact'))
debris = (root / 'Scripts/Mutants/RigDefeatDebris.gd').read_text()
assert '_theme == "grave"' in debris and 'piece.material = source.material' in debris
assert 'visual_key = "Gravebound"' in (root / 'Scenes/Dev/GraveboundStudio.tscn').read_text()
print('PASS: Gravebound cutout, hierarchy, motion, grave breakup and VFX contracts (static only)')
