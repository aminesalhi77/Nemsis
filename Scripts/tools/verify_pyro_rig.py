#!/usr/bin/env python3
"""Static checks only: no claim about how Pyro looks or moves in Godot."""
import json
from pathlib import Path
from PIL import Image, ImageChops

root = Path(__file__).resolve().parents[2]
base = root / 'Assets/Mutants/Pyro'
rig = json.loads((base / 'Pyro_Rig.json').read_text())
motion = json.loads((base / 'Pyro_Motion.json').read_text())
parts = rig['parts']
master = Image.open(base / rig['master']).convert('RGBA')
assert master.size == tuple(rig['master_size'])
assert master.getchannel('A').getextrema() == (0, 255)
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
assert 'PyroMouth.gd' in code and 'PyroEmbers.gd' in code
assert 'jaw.rotation' in (root / 'Scripts/Mutants/PyroMouth.gd').read_text()
assert 'clock = time' in (root / 'Scripts/Mutants/PyroEmbers.gd').read_text()
assert 'flame_clock' in (root / 'Scripts/Shaders/PyroFlame.gdshader').read_text()
assert 'visual_key = "Pyro"' in (root / 'Scenes/Dev/PyroStudio.tscn').read_text()
print('PASS: Pyro cutout reconstruction, hierarchy, motion contracts, flame clock and preview scene (static only)')
