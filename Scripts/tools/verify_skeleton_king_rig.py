#!/usr/bin/env python3
"""Offline art, hierarchy, animation and preview contracts; no runtime claim."""
import json
from pathlib import Path
from PIL import Image, ImageChops
from motion_files import load_motion
root = Path(__file__).resolve().parents[2]
base = root / 'Assets/Mutants/SkeletonKing'
rig = json.loads((base / 'SkeletonKing_Rig.json').read_text())
motion = load_motion(base / 'SkeletonKing_Motion.json')
parts = rig['parts']
master = Image.open(base / rig['master']).convert('RGBA')
assert master.size == tuple(rig['master_size']) == (840, 919)
assert master.getchannel('A').getextrema() == (0, 255)
assert {'head', 'torso', 'shoulder_l', 'shoulder_r', 'arm_l', 'arm_r', 'hand_l', 'hand_r', 'staff', 'crown', 'leg_l', 'leg_r'} <= set(parts)
assert set(motion['king_parts']) == set(parts) and motion['king_ambient']
reconstructed = Image.new('RGBA', master.size)
for name, part in sorted(parts.items(), key=lambda item: item[1]['z']):
    parent, seen = part['parent'], {name}
    while parent != 'root':
        assert parent in parts and parent not in seen
        seen.add(parent)
        parent = parts[parent]['parent']
    image = Image.open(base / part['image']).convert('RGBA')
    assert image.size == tuple(part['size'])
    origin = tuple(int(j - pivot) for j, pivot in zip(part['joint_in_master'], part['pivot']))
    reconstructed.alpha_composite(image, origin)
assert ImageChops.difference(master.getchannel('A'), reconstructed.getchannel('A')).getbbox() is None
for name in ('idle', 'attack', 'attack_terra', 'attack_mecha', 'attack_umbra', 'hurt', 'defeat', 'flex'):
    spec = motion['animations'][name]
    frames = [pose['frame'] for pose in spec['poses']]
    assert frames == sorted(set(frames)) and frames[0] == 0 and frames[-1] == spec['frames']
    assert all(set(pose['bones']) <= set(parts) | {'root'} for pose in spec['poses'])
    if name.startswith('attack'):
        expected = {'attack': ('Umbra', 'ranged'), 'attack_terra': ('Terra', 'ground_wave'), 'attack_mecha': ('Mecha', 'melee'), 'attack_umbra': ('Umbra', 'ranged')}
        assert (spec['gene'], spec['delivery']) == expected[name]
        assert spec['socket'] in parts and 0 < spec['release'] <= spec['impact'] <= spec['frames']
        assert spec['impact'] in frames
assert motion['animations']['idle']['loop'] and motion['animations']['flex']['personality']
assert motion['animations']['defeat']['breakup']['pile']
code = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert all(x in code for x in ('king_parts', 'king_ambient', 'SkeletonKingAmbient.gd', '_flame_clock'))
composer = (root / 'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert all(x in composer for x in ('_king_charge', '_king_eclipse', '_king_faultline', '_king_impact', '_mecha_drive'))
assert 'visual_key = "SkeletonKing"' in (root / 'Scenes/Dev/SkeletonKingStudio.tscn').read_text()
print('PASS: Skeleton King cutout, hierarchy, three attacks, effects and preview (static only)')
