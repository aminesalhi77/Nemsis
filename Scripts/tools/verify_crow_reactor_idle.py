#!/usr/bin/env python3
"""Crow Reactor idle study contracts; offline only, no runtime claim."""
import json
from pathlib import Path
from PIL import Image, ImageChops
root = Path(__file__).resolve().parents[2]
base = root / 'Assets/Mutants/CrowReactor'
rig = json.loads((base / 'CrowReactor_Rig.json').read_text())
motion = json.loads((base / 'CrowReactor_Motion.json').read_text())
parts = rig['parts']
master = Image.open(base / rig['master']).convert('RGBA')
assert master.size == tuple(rig['master_size']) == (825, 1035)
assert master.getchannel('A').getextrema() == (0, 255)
assert {'head', 'torso', 'pack', 'hose', 'shoulder_l', 'shoulder_r', 'arm_l', 'arm_r', 'hand_l', 'hand_r', 'leg_l', 'leg_r'} <= set(parts)
assert set(motion['crow_parts']) == set(parts) and motion['crow_ambient']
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
# The original cutout is reconstructed pixel-for-pixel over two backgrounds.
for background in ('#81909e', '#211c19'):
    source = Image.new('RGBA', master.size, background)
    rebuilt = source.copy()
    source.alpha_composite(master)
    rebuilt.alpha_composite(reconstructed)
    assert ImageChops.difference(source.convert('RGB'), rebuilt.convert('RGB')).getbbox() is None
assert set(motion['animations']) == {'idle', 'flex'}
spec = motion['animations']['idle']; poses = spec['poses']; frames = [pose['frame'] for pose in poses]
assert spec['loop'] and frames == sorted(set(frames)) and frames[0] == 0 and frames[-1] == spec['frames']
assert poses[0]['bones'] == poses[-1]['bones'] and len(poses) >= 20
assert all(set(pose['bones']) <= set(parts) | {'root'} for pose in poses)
assert len({pose['bones']['head']['angle'] for pose in poses}) > 8
assert len({pose['bones']['pack']['angle'] for pose in poses}) > 8
flex = motion['animations']['flex']
flex_frames = [pose['frame'] for pose in flex['poses']]
assert flex['personality'] and not flex['loop'] and flex_frames == sorted(set(flex_frames))
assert flex_frames[0] == 0 and flex_frames[-1] == flex['frames']
assert all(set(pose['bones']) <= set(parts) | {'root'} for pose in flex['poses'])
assert max(abs(pose['bones'].get('forearm_r', {}).get('angle', 0)) for pose in flex['poses']) >= 12
assert parts['hand_l']['parent'] == 'forearm_l' and parts['hand_r']['parent'] == 'forearm_r'
assert parts['forearm_l']['parent'] == 'arm_l' and parts['forearm_r']['parent'] == 'arm_r'
assert parts['claws_l']['parent'] == 'hand_l' and parts['claws_r']['parent'] == 'hand_r'
for pose in flex['poses']:
    for bone, channels in pose['bones'].items():
        assert channels.get('move', [0, 0]) == [0, 0], (pose['frame'], bone)
        assert abs(channels.get('angle', 0)) <= 18, (pose['frame'], bone)
assert motion['crow_flex']
flex_code = (root / 'Scripts/Mutants/CrowReactorFlex.gd').read_text()
assert all(x in flex_code for x in ('parts["pack"]', 'parts["claws_l"]', 'parts["claws_r"]', '_capsule_at', 'return_age'))
rig_code = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert all(x in rig_code for x in ('crow_parts', 'crow_ambient', 'CrowReactorIdle.gd', '_flame_clock', 'reactor_clock', 'CrowReactorFlex.gd', '_crow_flex.call'))
assert 'visual_key = "CrowReactor"' in (root / 'Scenes/Dev/CrowReactorStudio.tscn').read_text()
assert 'CrowReactor' in (root / 'Scripts/Mutants/MutantVisuals.gd').read_text()
print('PASS: Crow Reactor background cutout, articulated hierarchy, idle, personality and clock-driven effects (static only)')
