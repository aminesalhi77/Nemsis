#!/usr/bin/env python3
"""Ember Serpent's cutout and preview contracts; offline only."""
import json
from pathlib import Path
from PIL import Image, ImageChops
root = Path(__file__).resolve().parents[2]
base = root / 'Assets/Mutants/EmberSerpent'
rig = json.loads((base / 'EmberSerpent_Rig.json').read_text())
motion = json.loads((base / 'EmberSerpent_Motion.json').read_text())
parts = rig['parts']
master = Image.open(base / rig['master']).convert('RGBA')
assert master.size == tuple(rig['master_size']) == (1225, 695)
assert master.getchannel('A').getextrema() == (0, 255)
assert {'head', 'jaw', 'neck', 'tail', 'tail_flame', 'body_1', 'body_2', 'body_3', 'body_4', 'body_5', 'body_6', 'front_hand', 'front_leg', 'back_leg', 'rear_leg'} <= set(parts)
assert set(motion['serpent_parts']) == set(parts) and motion['serpent_ambient']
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
for name in ('idle', 'attack', 'attack_pyro', 'roar', 'hurt', 'defeat', 'flex'):
    spec = motion['animations'][name]
    frames = [pose['frame'] for pose in spec['poses']]
    assert frames == sorted(set(frames)) and frames[0] == 0 and frames[-1] == spec['frames']
    assert all(set(pose['bones']) <= set(parts) | {'root'} for pose in spec['poses'])
    if name.startswith('attack'):
        assert (spec['gene'], spec['delivery']) == ('Pyro', 'ranged')
        assert spec['socket'] in parts and 0 < spec['release'] < spec['impact'] <= spec['frames']
        assert spec['impact'] in frames
assert motion['animations']['idle']['loop'] and motion['animations']['flex']['personality']
idle = motion['animations']['idle']['poses']
assert idle[0]['bones'] == idle[-1]['bones'] and len(idle) >= 16
assert len({pose['bones']['body_3']['angle'] for pose in idle}) > 5
code = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert all(x in code for x in ('serpent_parts', 'serpent_ambient', 'EmberSerpentAmbient.gd', '_flame_clock'))
composer = (root / 'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert all(x in composer for x in ('_serpent_charge', '_serpent_breath', '_serpent_impact'))
assert 'visual_key = "EmberSerpent"' in (root / 'Scenes/Dev/EmberSerpentStudio.tscn').read_text()
assert 'actor.rig.play("roar", true)' in (root / 'Scripts/Mutants/CheesterStudio.gd').read_text()
print('PASS: Ember Serpent cutout, looping spine, roar, fire and preview (static only)')
