#!/usr/bin/env python3
"""Render a filmstrip of an authored clip without the engine.

This is a review tool, not a renderer for shipping art: it replays the same
bone maths MutantRig builds into Godot (child joints are stored relative to the
parent, rotation is about the bone origin, scale is non-uniform per bone) and
composites the cut parts in manifest z order. It exists so poses can be looked
at before they are trusted -- every clip shipped before this tool was authored
blind.

Usage:
    python Scripts/tools/preview_rig_poses.py <folder> <clip> [frames...]
    python Scripts/tools/preview_rig_poses.py WolfskinWarden attack_terra
    python Scripts/tools/preview_rig_poses.py WolfskinWarden flex 0,16,24,32,44

Writes /tmp/preview/<folder>_<clip>.png unless --out is given.
Requires Pillow, numpy.
"""
from pathlib import Path
import argparse
import json
import math

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]


def aff(translate=(0.0, 0.0), rotation=0.0, scale=(1.0, 1.0)):
    """2x3 affine, row-major, matching Godot's Transform2D ordering."""
    c, s = math.cos(rotation), math.sin(rotation)
    a = np.array([[c, -s], [s, c]]) @ np.diag(scale)
    return np.array([[a[0, 0], a[0, 1], translate[0]],
                     [a[1, 0], a[1, 1], translate[1]],
                     [0.0, 0.0, 1.0]])


def apply(m, p):
    v = m @ np.array([p[0], p[1], 1.0])
    return float(v[0]), float(v[1])


def sample(poses, fps, frame):
    """Cubic-eased sample taken the way the engine's key interpolation will."""
    keys = [(p['frame'], p['bones']) for p in poses]
    if frame <= keys[0][0]:
        return keys[0][1]
    if frame >= keys[-1][0]:
        return keys[-1][1]
    for i in range(len(keys) - 1):
        f0, a = keys[i]
        f1, b2 = keys[i + 1]
        if f0 <= frame <= f1:
            t = (frame - f0) / max(1e-6, f1 - f0)
            t = t * t * (3 - 2 * t)  # smoothstep, close to Godot cubic at keys
            out = {}
            for name in set(a) | set(b2):
                ca, cb = a.get(name, {}), b2.get(name, {})
                out[name] = {
                    'angle': ca.get('angle', 0.0) + (cb.get('angle', 0.0) - ca.get('angle', 0.0)) * t,
                    'move': [ca.get('move', [0, 0])[k] + (cb.get('move', [0, 0])[k] - ca.get('move', [0, 0])[k]) * t for k in (0, 1)],
                    'scale': [ca.get('scale', [1, 1])[k] + (cb.get('scale', [1, 1])[k] - ca.get('scale', [1, 1])[k]) * t for k in (0, 1)],
                }
            return out
    return {}


def world_matrices(rig, channels):
    parts = rig['parts']
    joints = {n: np.array(p['joint_in_master'], dtype=float) for n, p in parts.items()}
    joints['root'] = np.array([rig['master_size'][0] * 0.5, rig['master_size'][1]], dtype=float)
    # Root is a real bone in MutantRig, created at the bottom-centre of the
    # master. Seeding it with its rest translation makes every child's
    # accumulated matrix equal translate(joint) at rest, which is exactly what
    # the runtime's sprite.offset arithmetic assumes.
    root_channels = channels.get('root', {})
    root_move = root_channels.get('move', [0.0, 0.0])
    matrices = {'root': aff((float(joints['root'][0]) + root_move[0],
                             float(joints['root'][1]) + root_move[1]),
                            math.radians(root_channels.get('angle', 0.0)),
                            root_channels.get('scale', [1.0, 1.0]))}
    unresolved = set(parts)
    while unresolved:
        progressed = False
        for name in list(unresolved):
            parent = parts[name]['parent']
            if parent is not None and parent not in matrices:
                continue
            pm = matrices.get(parent, np.eye(3))
            rest = joints[name] - joints[parent] if parent else joints[name]
            ch = channels.get(name, {})
            move = ch.get('move', [0.0, 0.0])
            local = aff((rest[0] + move[0], rest[1] + move[1]),
                        math.radians(ch.get('angle', 0.0)),
                        ch.get('scale', [1.0, 1.0]))
            matrices[name] = pm @ local
            unresolved.discard(name)
            progressed = True
        if not progressed:
            raise SystemExit(f'unresolved bones: {unresolved}')
    return matrices, joints


def render(rig_path, motion_path, clip_name, frames, out_path, scale=0.5):
    rig = json.loads(Path(rig_path).read_text())
    motion = json.loads(Path(motion_path).read_text())
    spec = motion['animations'][clip_name]
    base = Path(rig_path).parent
    master_w, master_h = rig['master_size']
    parts = rig['parts']
    order = sorted(parts, key=lambda n: parts[n]['z'])
    cache = {n: Image.open(base / parts[n]['image']).convert('RGBA') for n in parts}

    # Render each pose at native master resolution, then downscale the strip.
    # Compositing straight into a scaled cell would put master-space bone
    # coordinates off canvas.
    # Extra headroom above the master so a leap clip is not cropped.
    full_w = int(master_w * 1.70)
    full_h = int(master_h * 1.20)
    canvas_w = int(full_w * scale)
    canvas_h = int(full_h * scale)
    strip = Image.new('RGBA', (canvas_w * len(frames), canvas_h), (18, 19, 26, 255))
    draw = ImageDraw.Draw(strip)
    try:
        font = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 20)
    except OSError:
        font = ImageFont.load_default()

    for index, frame in enumerate(frames):
        channels = sample(spec['poses'], spec['fps'], frame)
        matrices, joints = world_matrices(rig, channels)
        # Paint layer starts transparent; the background is added afterwards.
        # Compositing opaque parts onto an opaque cell silently drops alpha and
        # made the first previews look like solid black bands.
        cell = Image.new('RGBA', (full_w, full_h), (0, 0, 0, 0))
        for name in order:
            part = parts[name]
            art = cache[name]
            m = matrices[name]
            # Map the whole cell backwards through the part's absolute
            # transform, so rotation, per-bone scale and pivot all apply with no
            # crop arithmetic to get wrong. cell pixel (u,v) samples art pixel
            # inv(m) @ (u,v).
            # The sprite offset is -pivot in bone space, so art pixel a sits at
            # m @ (-pivot + a), not m @ a. Fold the pivot into the matrix before
            # inverting or every part drifts off the character.
            pivot = part['pivot']
            offset = np.array([[1.0, 0.0, -float(pivot[0])],
                               [0.0, 1.0, -float(pivot[1])],
                               [0.0, 0.0, 1.0]])
            inv = np.linalg.inv(m @ offset)
            coeffs = (inv[0, 0], inv[0, 1], inv[0, 2],
                      inv[1, 0], inv[1, 1], inv[1, 2])
            warped = art.transform((full_w, full_h), Image.AFFINE, data=coeffs,
                                   resample=Image.BICUBIC)
            cell.alpha_composite(warped)
        backing = Image.new('RGBA', (full_w, full_h), (24, 25, 33, 255))
        backing.alpha_composite(cell)
        cell = backing.resize((canvas_w, canvas_h), Image.LANCZOS)
        strip.alpha_composite(cell, (index * canvas_w, 0))
        label = f'f{frame}'
        if frame == spec.get('impact'):
            label += '  IMPACT'
        draw.text((index * canvas_w + 10, 8), label, fill=(255, 214, 120), font=font)
        draw.line([(index * canvas_w, 0), (index * canvas_w, canvas_h)], fill=(70, 70, 90))
    out_path = Path(out_path)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    strip.convert('RGB').save(out_path)
    print(f'{clip_name}: {len(frames)} frames -> {out_path}')


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('folder')
    parser.add_argument('clip')
    parser.add_argument('frames', nargs='?', default='')
    parser.add_argument('--out', default='')
    parser.add_argument('--scale', type=float, default=0.42)
    args = parser.parse_args()

    base = ROOT / 'Assets/Mutants' / args.folder
    rig_path = next(base.glob('*_Rig.json'))
    motion_path = next(base.glob('*_Motion.json'))
    motion = json.loads(motion_path.read_text())
    spec = motion['animations'][args.clip]
    if args.frames:
        frames = [int(x) for x in args.frames.split(',')]
    else:
        count = min(9, len(spec['poses']))
        keys = [p['frame'] for p in spec['poses']]
        step = max(1, len(keys) // count)
        frames = keys[::step][:count]
        if spec.get('impact') is not None and spec['impact'] not in frames:
            frames.append(spec['impact'])
            frames.sort()
    out = args.out or f'/tmp/preview/{args.folder}_{args.clip}.png'
    render(rig_path, motion_path, args.clip, frames, out, args.scale)


if __name__ == '__main__':
    main()
