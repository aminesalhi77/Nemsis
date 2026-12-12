#!/usr/bin/env python3
"""Structural checks only, not an animated or rendered test."""
import json
from PIL import Image
from pathlib import Path
from motion_files import load_motion
root = Path(__file__).resolve().parents[2]
manifest = root / 'Assets/Mutants/Cheester/Cheester_Motion.json'
data = load_motion(manifest)
clip = data['animations']['hurt']
rig = json.loads((root / 'Assets/Mutants/Cheester/Cheester_Rig.json').read_text())
assert clip['frames'] == 18 and clip['fps'] == 24 and not clip['loop']
assert [p['frame'] for p in clip['poses']] == [0, 1, 2, 4, 6, 9, 12, 15, 18]
assert clip['poses'][0]['bones'] == clip['poses'][-1]['bones'] == {}
assert all(set(p['bones']) <= set(rig['parts']) for p in clip['poses'])
legs = {'root','hip','thigh_l','thigh_r','shin_l','shin_r','boot_l','boot_r'}
assert all(not legs.intersection(p['bones']) for p in clip['poses'])
poses = {p['frame']: p['bones'] for p in clip['poses']}
assert abs(poses[4]['torso']['angle']) > abs(poses[6]['torso']['angle'])
assert abs(poses[6]['head']['angle']) > abs(poses[4]['head']['angle'])
assert abs(poses[6]['cape']['angle']) > abs(poses[4]['cape']['angle'])
assert data['cheester_hurt_reactor'] is True
assert data['animation_files']['hurt'].endswith('/Animations/hurt.json')
loader = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'settings.get("cheester_hurt_reactor", false)' in loader
assert '_cheester_hurt_reactor.call("sample", state, elapsed)' in loader
fx = (root / 'Scripts/Mutants/CheesterHurtReactor.gd').read_text()
assert 'animation_state == "hurt"' in fx and 'visible = _strength > 0.001' in fx
# Rest-pose alpha overlap near each of the animated anatomical pivots. This
# does not prove joints look connected in motion or remain collision-free.
base = root / 'Assets/Mutants/Cheester'
parts = data['runtime_parts']
images = {n: Image.open(base / v['image']).convert('RGBA').getchannel('A') for n,v in parts.items()}
def alpha(name, x, y):
    origin = parts[name]['origin']
    x, y = x - origin[0], y - origin[1]
    im = images[name]
    return im.getpixel((x,y)) if 0 <= x < im.width and 0 <= y < im.height else 0
for name in ('head','shoulder_l','upper_arm_l','forearm_l','fist_l','shoulder_r','upper_arm_r','forearm_r','fist_r','cape'):
    parent = rig['parts'][name]['parent']
    x,y = data['joint_overrides'][name]
    overlap = sum(alpha(name, px, py) > 96 and alpha(parent, px, py) > 96
                  for py in range(y-35,y+36) for px in range(x-35,x+36))
    assert overlap > 100, (name, parent, overlap)
print('PASS: hurt timing/lag, planted-leg tracks, rest-pose joint overlap and scoped VFX (static only)')
