#!/usr/bin/env python3
"""Static checks only: no claim about how Pyro looks or moves in Godot."""
import json
from pathlib import Path
from PIL import Image, ImageChops
from motion_files import load_motion

root = Path(__file__).resolve().parents[2]
base = root / 'Assets/Mutants/Pyro'
rig = json.loads((base / 'Pyro_Rig.json').read_text())
motion = load_motion(base / 'Pyro_Motion.json')
parts = rig['parts']
master = Image.open(base / rig['master']).convert('RGBA')
assert master.size == tuple(rig['master_size'])
assert master.getchannel('A').getextrema() == (0, 255)
# Formerly missing tail and right toes must survive the source cut.
for point in ((42, 450), (35, 490), (540, 664)):
    assert master.getchannel('A').getpixel(point) > 200, point
assembled = Image.new('RGBA', master.size)
for name, part in sorted(parts.items(), key=lambda item: item[1]['z']):
    seen = {name}
    parent = part['parent']
    while parent != 'root':
        assert parent in parts and parent not in seen, (name, parent)
        seen.add(parent)
        parent = parts[parent]['parent']
    image = Image.open(base / part['image']).convert('RGBA')
    assert image.size == tuple(part['size'])
    origin = tuple(int(j - p) for j, p in zip(part['joint_in_master'], part['pivot']))
    assembled.alpha_composite(image, origin)
assert ImageChops.difference(master.getchannel('A'), assembled.getchannel('A')).getbbox() is None
assert set(motion['flame_parts']) <= set(parts)
assert parts['jaw']['parent'] == 'head' and motion['pyro_mouth']
assert motion['blink_eyes'] and set(motion['embers']) <= set(parts)
assert motion['pyro_flex_fire'] and set(motion['flame_parts']) == set(parts)
assert all('seam_' + name in parts for name in ('neck', 'shoulder_l', 'shoulder_r', 'hip_l', 'hip_r', 'tailbase'))
flex = motion['animations']['flex']
assert flex['frames'] == 108 and flex['fps'] == 24
poses = {p['frame']: p['bones'] for p in flex['poses']}
assert poses[36]['jaw']['angle'] >= 12 and poses[36]['orb']['move'][0] < -60
assert poses[44]['orb']['scale'][0] < .1 and poses[96]['orb']['scale'] == [1, 1]
assert any(p['bones'].get('jaw', {}).get('angle', 0) > 5 for p in motion['animations']['attack_pyro']['poses'])
assert motion['animations']['defeat']['poses'][-1]['bones']['torso']['angle'] <= -35
assert motion['animations']['defeat']['frames'] > motion['animations']['hurt']['frames']
for name in ('idle', 'attack', 'attack_pyro', 'hurt', 'defeat', 'flex'):
    spec = motion['animations'][name]
    frames = [p['frame'] for p in spec['poses']]
    assert frames == sorted(set(frames)) and frames[0] == 0 and frames[-1] == spec['frames']
    for pose in spec['poses']:
        assert set(pose['bones']) <= set(parts) | {'root'}
    if name.startswith('attack'):
        assert spec['gene'] == 'Pyro' and spec['delivery'] == 'ranged'
        assert spec['socket'] in parts and 0 < spec['release'] < spec['impact'] <= spec['frames']
        assert spec['impact'] in frames
assert motion['animations']['idle']['loop'] and not motion['animations']['flex']['loop']
assert motion['animations']['flex']['personality']
code = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'flame_parts' in code and 'flame_clock' in code and '_update_flame()' in code
assert 'PyroMouth.gd' in code and 'PyroEmbers.gd' in code and 'PyroFlexFire.gd' in code
assert 'set_shader_parameter("cooling", 0.0)' in code
assert '0.0 if state == "defeat" else 1.0 + flare' in code
assert 'effect.call("sample", _flame_clock, flare)' in code
assert 'jaw.rotation' in (root / 'Scripts/Mutants/PyroMouth.gd').read_text()
assert 'clock = time' in (root / 'Scripts/Mutants/PyroEmbers.gd').read_text()
shader = (root / 'Scripts/Shaders/PyroFlame.gdshader').read_text()
assert 'flame_clock' in shader and 'cooling' in shader and 'stone' in shader and 'crack' in shader
composer = (root / 'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert '_pyro_charge' in composer and '_pyro_flame' in composer and '_pyro_impact' in composer
assert 'visual_key = "Pyro"' in (root / 'Scenes/Dev/PyroStudio.tscn').read_text()
print('PASS: Pyro cutout reconstruction, hierarchy, motion contracts, flame clock and preview scene (static only)')
