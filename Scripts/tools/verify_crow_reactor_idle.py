#!/usr/bin/env python3
"""Crow Reactor idle study contracts; offline only, no runtime claim."""
import json
from pathlib import Path
from PIL import Image, ImageChops
from motion_files import load_motion
root = Path(__file__).resolve().parents[2]
base = root / 'Assets/Mutants/CrowReactor'
rig = json.loads((base / 'CrowReactor_Rig.json').read_text())
motion = load_motion(base / 'CrowReactor_Motion.json')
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
assert set(motion['animations']) == {'idle', 'flex', 'attack', 'attack_mecha', 'hurt', 'defeat', 'attack_umbra', 'attack_pyro', 'flex_spark'}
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

# The control skeleton is retained, but character pixels render through ONE
# full-source surface, not independently visible cutout pieces.
assert motion['crow_single_surface']
assert 'ContinuousCrowSurface' in rig_code
assert '(art[part_name] as Sprite2D).hide()' in rig_code
assert 'CrowReactorSurface.gdshader' in rig_code and 'CrowReactorSurfaceMapper.gd' in rig_code
surface = (root / 'Scripts/Shaders/CrowReactorSurface.gdshader').read_text()
assert 'pixel = texture(TEXTURE, source)' in surface
assert 'sample_surface' in flex_code
# Check finite-difference Jacobians of the matching smooth UV warp at every
# authored key pose. A positive determinant guards against local foldovers;
# it is a geometry check, not a substitute for a Godot visual review.
import math

def warp(uv, angles):
    x, y = uv
    def region(cx, cy, rx, ry):
        return math.exp(-2.0 * (((x-cx)/rx)**2 + ((y-cy)/ry)**2))
    torso, head, pack, la, ra, lc, rc = angles
    dx = (region(.49,.48,.34,.34)*torso*.032 + region(.71,.25,.28,.24)*head*.055
          + region(.26,.19,.25,.22)*pack*.045 + region(.16,.55,.20,.32)*la*.075
          + region(.78,.55,.22,.31)*ra*.075 + region(.13,.73,.17,.18)*lc*.035
          + region(.82,.69,.16,.18)*rc*.035)
    dy = (region(.49,.48,.34,.34)*-abs(torso)*.010 + region(.71,.25,.28,.24)*head*.018
          - region(.26,.19,.25,.22)*pack*.018 - region(.16,.55,.20,.32)*la*.022
          + region(.78,.55,.22,.31)*ra*.022 + region(.13,.73,.17,.18)*lc*.012
          - region(.82,.69,.16,.18)*rc*.012)
    return x-dx, y-dy

minimum = 1.0
for name in ('idle', 'flex', 'flex_spark', 'attack_mecha', 'hurt', 'defeat', 'attack_umbra', 'attack_pyro'):
    for pose in motion['animations'][name]['poses']:
        bones = pose['bones']
        def angle(bone):
            return math.radians(bones.get(bone, {}).get('angle', 0.0))
        angles = (angle('torso'), angle('head'), angle('pack'), angle('arm_l')+angle('forearm_l'),
                  angle('arm_r')+angle('forearm_r'), angle('claws_l'), angle('claws_r'))
        h = .0001
        for ix in range(17):
            for iy in range(17):
                uv = (ix/16, iy/16)
                v = warp(uv, angles)
                vx = warp((uv[0]+h,uv[1]), angles)
                vy = warp((uv[0],uv[1]+h), angles)
                det = ((vx[0]-v[0])*(vy[1]-v[1]) - (vx[1]-v[1])*(vy[0]-v[0])) / (h*h)
                minimum = min(minimum, det)
assert minimum > .5, minimum
print(f'PASS: one-surface UV warp has positive sampled Jacobian (minimum {minimum:.3f}; static only)')
# Attachment mapping inverts the same displacement, so the capsule and glows
# follow the displayed surface instead of the now-hidden cutout transforms.
mapper = (root / 'Scripts/Mutants/CrowReactorSurfaceMapper.gd').read_text()
assert 'for i in range(6)' in mapper and 'display = source + displacement(display, angles)' in mapper
assert 'CROW_SURFACE_MAPPER.map_point' in rig_code and 'SURFACE_MAPPER.map_point' in flex_code
for pose in motion['animations']['flex']['poses']:
    bones = pose['bones']
    def angle(bone):
        return math.radians(bones.get(bone, {}).get('angle', 0.0))
    angles = (angle('torso'), angle('head'), angle('pack'), angle('arm_l')+angle('forearm_l'),
              angle('arm_r')+angle('forearm_r'), angle('claws_l'), angle('claws_r'))
    for source in ((340/825,95/1035), (110/825,768/1035), (700/825,713/1035)):
        display = source
        for _ in range(6):
            sampled = warp(display, angles)
            display = (source[0] + display[0] - sampled[0], source[1] + display[1] - sampled[1])
        recovered = warp(display, angles)
        assert math.hypot(recovered[0]-source[0], recovered[1]-source[1]) < .00001
print('PASS: flex attachment points track the one-surface deformation (static math only)')

# Attack timing and pose contracts, including interpolated deformation.
attack = motion['animations']['attack_mecha']
assert motion['animations']['attack'] != attack  # legacy fallback remains independent
assert (attack['fps'], attack['frames'], attack['release'], attack['impact'], attack['sustain_end']) == (24, 96, 28, 44, 58)
assert attack['gene'] == 'Mecha' and attack['delivery'] == 'ranged' and attack['socket'] == 'claws_r'
assert attack['interpolation'] == 'linear' and not attack['loop']
poses = attack['poses']
assert poses[0]['frame'] == 0 and poses[-1]['frame'] <= attack['frames']
assert all(a['frame'] < b['frame'] for a, b in zip(poses, poses[1:]))
def pose_angles(pose):
    bones = pose['bones']
    def angle(name): return math.radians(bones.get(name, {}).get('angle', 0))
    return (angle('torso'), angle('head'), angle('pack'), angle('arm_l') + angle('forearm_l'),
            angle('arm_r') + angle('forearm_r'), angle('claws_l'), angle('claws_r'))
for a, b in [pair for name in ('idle', 'flex', 'attack_mecha', 'hurt', 'defeat', 'attack_umbra', 'attack_pyro', 'flex_spark') for pair in zip(motion['animations'][name]['poses'], motion['animations'][name]['poses'][1:])]:
    aa, bb = pose_angles(a), pose_angles(b)
    for step in range(5):
        t = step / 4
        angles = tuple(x * (1-t) + y * t for x, y in zip(aa, bb))
        for ix in range(11):
            for iy in range(11):
                uv = (ix/10, iy/10); h = .0001
                v = warp(uv, angles); vx = warp((uv[0]+h, uv[1]), angles); vy = warp((uv[0], uv[1]+h), angles)
                assert ((vx[0]-v[0])*(vy[1]-v[1]) - (vx[1]-v[1])*(vy[0]-v[0])) / (h*h) > .5
        source = ((parts['claws_r']['joint_in_master'][0] + attack['tip'][0])/825,
                  (parts['claws_r']['joint_in_master'][1] + attack['tip'][1])/1035)
        display = source
        for _ in range(6):
            sampled = warp(display, angles)
            display = (source[0] + display[0] - sampled[0], source[1] + display[1] - sampled[1])
        recovered = warp(display, angles)
        assert math.hypot(recovered[0]-source[0], recovered[1]-source[1]) < .00001
assert 'root_pose * CROW_SURFACE_MAPPER.map_point' in rig_code
assert '_crow_surface.transform = root_pose *' in rig_code
composer = (root / 'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert all(x in composer for x in ('_crow_charge(', '_crow_discharge(', '_crow_impact(', 'and str(spec["gene"]) == "Mecha"'))
print('PASS: Crow attack timing, interpolated warp, mapped socket and VFX routing (static only)')

# Hurt is a single deterministic, reversible preview clip, with visible lag.
hurt = motion['animations']['hurt']
assert hurt['frames'] == 36 and hurt['fps'] == 24 and not hurt['loop']
assert hurt['interpolation'] == 'linear'
assert [p['frame'] for p in hurt['poses']] == [0, 2, 3, 7, 11, 15, 20, 25, 30, 36]
assert hurt['poses'][0]['bones'] == hurt['poses'][-1]['bones'] == {}
assert all(set(p['bones']) <= set(parts) | {'root'} for p in hurt['poses'])
assert hurt['poses'][2]['bones']['head']['angle'] != hurt['poses'][3]['bones']['head']['angle']
ambient = (root / 'Scripts/Mutants/CrowReactorIdle.gd').read_text()
assert 'state == "hurt"' in ambient and 'draw_line(point, point - direction' in ambient
assert 'elif state == "hurt":' in rig_code and 'power_charge = 1.0 - smoothstep' in rig_code
print('PASS: Crow hurt timing, surface warp, lag and deterministic pressure burst (static only)')

defeat = motion['animations']['defeat']
assert (defeat['fps'], defeat['frames'], defeat['loop'], defeat['interpolation']) == (24, 108, False, 'linear')
assert 'breakup' not in defeat
dposes = defeat['poses']
assert [p['frame'] for p in dposes] == [0, 8, 18, 28, 41, 51, 62, 72, 84, 108]
assert dposes[0]['bones'] == {} and dposes[-1]['bones'] == dposes[-2]['bones']
assert all(set(p['bones']) <= set(parts) | {'root'} for p in dposes)
assert all(all(v > 0 for v in p['bones'].get('root', {}).get('scale', [1, 1])) for p in dposes)
fx = (root / 'Scripts/Mutants/CrowReactorDefeat.gd').read_text()
assert all(part in fx for part in ('motion == "defeat"', 'reactor = point', 'draw_arc(reactor', 'draw_set_transform(Vector2.ZERO', 'elapsed - 1.7'))
assert '_crow_defeat.call("sample", "idle" if state == "defeat" else state, elapsed, reactor_point)' in rig_code
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig_code
assert 'set_shader_parameter("shutdown"' in rig_code and 'uniform float shutdown' in surface
print('PASS: legacy defeat data retained; live Crow defeat uses shared ash (static only)')

flock = motion['animations']['attack_umbra']
assert (flock['gene'], flock['delivery'], flock['fps'], flock['frames']) == ('Umbra', 'ranged', 24, 96)
assert (flock['release'], flock['impact'], flock['sustain_end']) == (29, 48, 50)
assert flock['socket'] == 'claws_r' and not flock['loop'] and flock['interpolation'] == 'linear'
fposes = flock['poses']
assert fposes[0]['frame'] == 0 and fposes[-1]['frame'] == 96
assert fposes[0]['bones'] == fposes[-1]['bones'] == {}
assert all(a['frame'] < b['frame'] for a,b in zip(fposes, fposes[1:]))
assert all(set(p['bones']) <= set(parts) | {'root'} for p in fposes)
assert all(part in composer for part in ('_crow_umbra = str(context["identity"]) == "CrowReactor" and str(spec["gene"]) == "Umbra"', '_crow_shadow_charge(', '_crow_shadow_flock(', '_crow_shadow_bird(', '_crow_shadow_impact('))
print('PASS: Crow Umbra attack timing, interpolated warp and identity-specific flock routing (static only)')

furnace = motion['animations']['attack_pyro']
assert (furnace['gene'], furnace['delivery'], furnace['fps'], furnace['frames']) == ('Pyro', 'ranged', 24, 108)
assert (furnace['release'], furnace['impact'], furnace['sustain_end']) == (30, 48, 64)
assert furnace['socket'] == 'claws_r' and not furnace['loop'] and furnace['interpolation'] == 'linear'
fposes = furnace['poses']
assert fposes[0]['frame'] == 0 and fposes[-1]['frame'] == 108
assert fposes[0]['bones'] == fposes[-1]['bones'] == {}
assert all(a['frame'] < b['frame'] for a,b in zip(fposes, fposes[1:]))
assert all(set(p['bones']) <= set(parts) | {'root'} for p in fposes)
assert all(part in composer for part in ('_crow_pyro = str(context["identity"]) == "CrowReactor" and str(spec["gene"]) == "Pyro"', '_crow_furnace_charge(', '_crow_furnace_plume(', '_crow_furnace_impact('))
print('PASS: Crow Pyro attack timing, interpolated warp and identity-specific furnace routing (static only)')

spark = motion['animations']['flex_spark']
assert flex['variants'] == ['flex', 'flex_spark']
assert spark['personality'] and not spark['loop'] and spark['interpolation'] == 'linear'
assert (spark['fps'], spark['frames']) == (flex['fps'], flex['frames']) == (24, 192)
sp = spark['poses']
assert sp[0]['frame'] == 0 and sp[-1]['frame'] == 192 and sp[0]['bones'] == sp[-1]['bones'] == {}
assert all(a['frame'] < b['frame'] for a, b in zip(sp, sp[1:]))
assert all(set(p['bones']) <= set(parts) | {'root'} for p in sp)
assert 'personality_motion if state == "flex" else state' in rig_code
assert all(s in flex_code for s in ('motion == "flex_spark"', 'variant == "flex_spark"', '_spark_at(', '_draw_spark()', 'root_pose * SURFACE_MAPPER.map_point(Vector2(590, 225)'))
print('PASS: Crow spark personality variant timing, interpolated surface and sampled prop routing (static only)')
