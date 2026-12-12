#!/usr/bin/env python3
"""Dread Cavalier's art and presentation contracts, offline only."""
import json
from pathlib import Path
from PIL import Image, ImageChops
root = Path(__file__).resolve().parents[2]
base = root / 'Assets/Mutants/DreadCavalier'
rig = json.loads((base / 'DreadCavalier_Rig.json').read_text())
from motion_files import load_motion
motion = load_motion(base / 'DreadCavalier_Motion.json')
parts = rig['parts']
master = Image.open(base / rig['master']).convert('RGBA')
assert master.size == tuple(rig['master_size']) == (980, 815)
assert master.getchannel('A').getextrema() == (0, 255)
assert not any(r == 255 and g == 0 and b == 255 and a for r, g, b, a in master.getdata())
assert {'horse_body', 'horse_head', 'horse_neck', 'rider', 'rider_head', 'tail', 'mane', 'scythe', 'leg_back_l', 'leg_back_r', 'leg_front_l', 'leg_front_r'} <= set(parts)
assert set(motion['cavalier_parts']) == set(parts) and motion['cavalier_ambient']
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
expected = {'attack': ('Umbra', 'ranged'), 'attack_umbra': ('Umbra', 'ranged'), 'attack_terra': ('Terra', 'ground_wave'), 'attack_aether': ('Aether', 'melee'), 'attack_pyro': ('Pyro', 'ranged')}
for name in ('idle', *expected, 'hurt', 'defeat', 'flex'):
    spec = motion['animations'][name]
    frames = [pose['frame'] for pose in spec['poses']]
    assert frames == sorted(set(frames)) and frames[0] == 0 and frames[-1] == spec['frames']
    assert all(set(pose['bones']) <= set(parts) | {'root'} for pose in spec['poses'])
    if name in expected:
        assert (spec['gene'], spec['delivery']) == expected[name]
        assert spec['socket'] in parts and 0 < spec['release'] <= spec['impact'] <= spec['frames']
        assert spec['impact'] in frames
assert motion['animations']['idle']['loop'] and motion['animations']['flex']['personality']
code = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert all(x in code for x in ('cavalier_parts', 'cavalier_ambient', 'DreadCavalierAmbient.gd', '_flame_clock'))
composer = (root / 'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert all(x in composer for x in ('_cavalier_charge', '_cavalier_crescent', '_cavalier_gallop', '_cavalier_stampede', '_cavalier_impact'))
assert 'visual_key = "DreadCavalier"' in (root / 'Scenes/Dev/DreadCavalierStudio.tscn').read_text()
print('PASS: Dread Cavalier cutout, hierarchy, four attacks, effects and preview (static only)')
