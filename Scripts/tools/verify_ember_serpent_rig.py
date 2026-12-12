#!/usr/bin/env python3
"""Ember Serpent's cutout and preview contracts; offline only."""
import json
from pathlib import Path
from PIL import Image, ImageChops
root = Path(__file__).resolve().parents[2]
base = root / 'Assets/Mutants/EmberSerpent'
rig = json.loads((base / 'EmberSerpent_Rig.json').read_text())
from motion_files import load_motion
motion = load_motion(base / 'EmberSerpent_Motion.json')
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

# Legendary attacks share the preview clock; visual approval remains pending.
dark = motion['animations']['attack_umbra']
assert (dark['gene'], dark['delivery'], dark['fps'], dark['frames']) == ('Umbra', 'ranged', 24, 120)
assert (dark['release'], dark['impact'], dark['sustain_end']) == (48, 72, 72)
assert dark['socket'] == 'jaw' and dark['tip'] == [70, 0] and dark['interpolation'] == 'linear'
assert not dark['loop']
poses = dark['poses']; frames = [p['frame'] for p in poses]
assert frames == sorted(set(frames)) and frames[0] == 0 and frames[-1] == 120
assert dark['release'] in frames and dark['impact'] in frames
assert poses[0]['bones'] == poses[-1]['bones']
assert all(v['angle'] == 0 for v in poses[0]['bones'].values())
assert all(set(p['bones']) == {'body_3', 'tail', 'neck'} for p in poses)
assert max(abs(p['bones'].get('neck', {}).get('angle', 0)) for p in poses) >= 9
assert all(x in composer for x in ('_serpent_dark = _serpent and str(spec["gene"]) == "Umbra"',
    '_serpent_black_charge(', '_serpent_black_orb(', '_serpent_black_projectile(', '_serpent_black_impact(',
    '_socket.call(release, tip)', 'if seconds < contact:', 'launch.lerp(target, clampf(reach, 0.0, 1.0))'))
# The release ball starts at the final unpulsed charge offset and travels to
# contact for either facing direction; this does not replace a visual review.
import math
for launch, target in (((0, 0), (700, 40)), ((30, 10), (-700, -20))):
    dx, dy = target[0]-launch[0], target[1]-launch[1]
    length = math.hypot(dx, dy); direction = (dx/length, dy/length); unit = 1.0
    charge = tuple(launch[i] + direction[i] * 48.0 * unit * .72 for i in (0,1))
    def position(reach):
        return tuple(launch[i]*(1-reach)+target[i]*reach+direction[i]*48.0*unit*(1-reach)*.72 for i in (0,1))
    assert math.dist(position(0), charge) < 1e-8 and math.dist(position(1), target) < 1e-8
    assert math.dist(position(.5), target) < math.dist(position(0), target)
print('PASS: Black Sun authored timing, identity routing and two-direction projectile trajectory (static only)')

for key, gene, delivery, release, impact in (('attack_aether','Aether','ranged',29,47), ('attack_terra','Terra','ground_wave',30,47)):
    spec = motion['animations'][key]
    assert (spec['gene'], spec['delivery'], spec['fps'], spec['frames']) == (gene, delivery, 24, 96)
    assert (spec['release'], spec['impact'], spec['socket'], spec['tip']) == (release, impact, 'jaw', [70,0])
    frames = [pose['frame'] for pose in spec['poses']]
    assert frames == sorted(set(frames)) and frames[0] == 0 and frames[-1] == spec['frames']
    assert release in frames and impact in frames and spec['poses'][0]['bones'] == spec['poses'][-1]['bones']
    assert not spec['loop'] and spec['interpolation'] == 'linear'
    assert all(set(p['bones']) <= set(parts) | {'root'} for p in spec['poses'])
    assert max(abs(p['bones'].get('neck', {}).get('angle', 0)) for p in spec['poses']) >= (9 if key == 'attack_aether' else 14)
for key in ('_serpent_aether = _serpent and str(spec["gene"]) == "Aether"', '_serpent_terra = _serpent and str(spec["gene"]) == "Terra"', '_serpent_celestial_charge(', '_serpent_celestial_surge(', '_serpent_celestial_impact(', '_serpent_fault_charge(', '_serpent_fault_wave(', '_serpent_fault_impact(', 'local_age: float = _time - lerpf(release, contact, u)'):
    assert key in composer
for path in ('Data/mutants.json', 'Data/game_data.json'):
    entry = next(m for m in json.loads((root/path).read_text())['mutants'] if m['id'] == 'mutant_112')
    assert entry['rarity'] == 'Legendary' and entry['genes'] == ['Pyro','Umbra','Aether','Terra']
    assert [attack['animation'] for attack in entry['gene_attacks']] == ['attack_pyro','attack_umbra','attack_aether','attack_terra']
    assert all(attack['status'] == 'animated' for attack in entry['gene_attacks'])
shop = (root/'Scripts/UI/ShopData.gd').read_text()
import re
card = re.search(r'\{\s*"id": "mutant_112".*?\}', shop, re.S).group(0)
assert '"rarity": "Legendary"' in card and '"visual_rarity": "Legendary"' in card
assert '"Legendary": 180' in shop
print('PASS: Celestial Coil, Furnace Fault and Legendary catalog/shop contracts (static only)')
