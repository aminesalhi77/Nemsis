#!/usr/bin/env python3
"""Key the wolf-pelt warden and author overlapping rigid-part art + rig manifest.

Contract matches build_sovereign_rig.py: visible-paint partition, silhouette
completion, 6 px seam support, no sprite sheets.

Two-stage cut, because this character fuses fur to every limb:
  1. Claim the head group, the wolf pelt, the collar, the hanging paw clasps
     and the sword by hand. These are props and outer silhouette, and they must
     never be dragged around by an arm bone.
  2. Split what is left -- the actual body -- with a geodesic Voronoi partition
     driven by bone midpoints. The bisector between two neighbouring bones
     lands on the real joint crease, so no straight-scan bands are needed and
     the thick arms cannot flood into the torso.

Requires Pillow, numpy, scipy, scikit-image.
"""
from pathlib import Path
import json
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import binary_opening
from skimage.segmentation import watershed
from write_texture_import import write_import

ROOT = Path(__file__).resolve().parents[2]
BASE = ROOT / 'Assets/Mutants/WolfskinWarden'
NAME = 'WolfskinWarden'


def stroke(points, width, taper=1.0):
    """Thick polyline -> polygon. Used for the diagonal blade."""
    left, right = [], []
    for i, (x, y) in enumerate(points):
        if i == 0:
            dx, dy = points[1][0] - x, points[1][1] - y
        elif i == len(points) - 1:
            dx, dy = x - points[i - 1][0], y - points[i - 1][1]
        else:
            dx = points[i + 1][0] - points[i - 1][0]
            dy = points[i + 1][1] - points[i - 1][1]
        length = (dx * dx + dy * dy) ** 0.5 or 1.0
        nx, ny = -dy / length, dx / length
        # Taper the far end so the tip is a point, not a blunt cap.
        w = width * (1.0 - taper * (i / max(1, len(points) - 1)))
        left.append((x + nx * w, y + ny * w))
        right.append((x - nx * w, y - ny * w))
    return left + right[::-1]


def capsule(p0, p1, r0, r1, steps=14):
    """Tapered capsule -> polygon. Deterministic limb claim: the arm sits inside
    a known tube, so the fur around it can be claimed as pelt without guessing
    at colour, and the arm can never be dragged off with the fur."""
    (x0, y0), (x1, y1) = p0, p1
    dx, dy = x1 - x0, y1 - y0
    length = (dx * dx + dy * dy) ** 0.5 or 1.0
    nx, ny = -dy / length, dx / length
    left, right = [], []
    for i in range(steps + 1):
        t = i / steps
        x, y, r = x0 + dx * t, y0 + dy * t, r0 + (r1 - r0) * t
        left.append((x + nx * r, y + ny * r))
        right.append((x - nx * r, y - ny * r))
    return left + right[::-1]


# The arm chain, as tubes around the actual limb. Radii measured off the art:
# the deltoid and bicep are the widest points, the wrist the narrowest.
ARMS = [
    ('upper_arm_l', capsule((620, 520), (600, 792), 80, 70)),
    ('forearm_l',   capsule((600, 792), (572, 1002), 70, 56)),
    ('hand_l',      capsule((566, 1010), (516, 1136), 52, 44)),
    ('upper_arm_r', capsule((1200, 520), (1240, 792), 82, 72)),
    ('forearm_r',   capsule((1240, 792), (1292, 1002), 72, 58)),
    ('hand_r',      capsule((1292, 1010), (1250, 1156), 54, 46)),
]

# Head group: the wolf muzzle overlaps the man's face, so these three are
# authored by hand and never handed to the watershed.
HEAD_POLYGONS = [
    [(704, 216), (756, 204), (824, 206), (872, 222), (896, 252), (898, 292),
     (880, 326), (852, 350), (818, 358), (786, 352), (752, 340), (726, 320),
     (708, 288), (696, 250)],
    [(734, 344), (832, 350), (848, 404), (836, 434), (768, 438), (730, 412)],
]
WOLF_POLYGONS = [
    [(596, 92), (632, 60), (688, 40), (740, 34), (800, 36), (852, 52),
     (884, 84), (878, 118), (838, 140), (800, 152), (760, 164), (712, 172),
     (664, 172), (624, 158), (600, 128)],
    [(604, 96), (648, 44), (700, 8), (720, 30), (686, 84), (654, 116)],
    [(806, 40), (858, 6), (916, 0), (940, 34), (890, 70), (840, 78)],
    [(608, 150), (668, 158), (720, 160), (768, 156), (776, 178), (742, 196),
     (700, 200), (656, 196), (618, 182)],
    [(878, 130), (926, 150), (972, 200), (1010, 270), (1036, 350), (1040, 430),
     (1014, 470), (972, 430), (944, 350), (916, 262), (888, 190)],
    [(596, 130), (640, 140), (676, 168), (690, 210), (676, 244), (628, 226),
     (592, 190)],
]
HAIR_POLYGONS = [
    [(700, 214), (762, 202), (828, 206), (876, 224), (900, 250), (874, 240),
     (824, 220), (768, 220), (722, 236), (700, 250)],
    [(700, 236), (742, 232), (752, 300), (744, 380), (726, 450), (700, 496),
     (668, 470), (676, 386), (686, 306)],
    [(880, 240), (910, 262), (924, 340), (930, 424), (952, 486), (922, 510),
     (898, 430), (886, 340), (878, 272)],
]

# Outer silhouette props claimed before the body split.
PELT_POLYGONS = [
    # Left drape, hanging outside the left arm.
    [(566, 468), (500, 522), (456, 602), (430, 700), (420, 820), (426, 940),
     (442, 1042), (468, 1130), (504, 1202), (548, 1246), (564, 1180),
     (536, 1082), (520, 962), (526, 842), (546, 722), (578, 612)],
    # Right drape.
    [(1152, 470), (1232, 502), (1300, 562), (1362, 642), (1402, 742),
     (1422, 852), (1426, 962), (1410, 1062), (1380, 1152), (1332, 1222),
     (1282, 1262), (1266, 1190), (1296, 1092), (1306, 982), (1292, 862),
     (1266, 746), (1226, 642), (1182, 552)],
    # Mass behind the shoulders and head.
    [(604, 302), (662, 242), (762, 202), (900, 202), (1040, 242), (1122, 322),
     (1180, 422), (1152, 470), (1000, 442), (880, 422), (760, 432), (662, 422),
     (612, 372)],
]
COLLAR_POLYGONS = [
    [(600, 430), (662, 380), (742, 358), (862, 358), (982, 380), (1062, 420),
     (1102, 470), (1042, 502), (962, 470), (880, 462), (800, 470), (722, 482),
     (662, 502), (610, 482)],
]
CLASP_POLYGONS = [
    [(700, 510), (782, 530), (802, 620), (772, 702), (720, 716), (692, 640)],
    [(910, 520), (992, 546), (1002, 632), (962, 712), (916, 716), (890, 632)],
]
# Blade runs tip -> guard along a diagonal; stroke() keeps the width even.
SWORD_POLYGONS = [
    stroke([(36, 1798), (170, 1700), (300, 1562), (420, 1402), (500, 1252),
            (546, 1162), (578, 1104)], 52, taper=0.85),
    stroke([(556, 1128), (596, 1100)], 34, taper=0.0),
    # Crossguard.
    [(470, 1058), (556, 1062), (626, 1074), (648, 1104), (600, 1148),
     (556, 1208), (516, 1240), (486, 1196), (508, 1132), (462, 1102)],
    # Grip and pommel.
    stroke([(520, 1006), (566, 968)], 30, taper=0.0),
    [(504, 900), (556, 884), (594, 918), (566, 958), (512, 952)],
]

# The kilt hangs over both thighs, so it belongs to the hip bone and must not
# be split by the leg bisector.
HIP_POLYGONS = [
    [(566, 1140), (700, 1104), (860, 1096), (1020, 1112), (1126, 1156),
     (1148, 1290), (1128, 1400), (1060, 1500), (960, 1548), (860, 1560),
     (760, 1520), (664, 1470), (586, 1330)],
]

CLAIMED = [
    ('head', HEAD_POLYGONS), ('wolf_cowl', WOLF_POLYGONS), ('hair', HAIR_POLYGONS),
    ('collar', COLLAR_POLYGONS), ('pelt_clasp', CLASP_POLYGONS),
    ('sword', SWORD_POLYGONS),
]

# Seeds for the geodesic Voronoi split of the body that the claims leave over.
# The arms are cut by capsules instead, so they are absent here.

# Bone midpoints that drive the geodesic Voronoi split of the remaining body.
SEEDS = {
    'torso':       [(860, 780), (860, 620), (860, 900)],
    # Hip needs seeds down the kilt centre or the long kilt is captured by the
    # nearer thigh seeds and both legs swing the skirt with them.
    'hip':         [(860, 1250), (860, 1440), (790, 1180), (930, 1180)],
    'thigh_l':     [(742, 1400)],
    'thigh_r':     [(1152, 1400)],
    'shin_l':      [(662, 1660)],
    'shin_r':      [(1182, 1660)],
    'boot_l':      [(640, 1872)],
    'boot_r':      [(1232, 1872)],
}

JOINTS = {
    'root': (860, 1180), 'hip': (858, 1150), 'torso': (858, 1040),
    'collar': (868, 430), 'pelt': (880, 420), 'pelt_clasp': (846, 508),
    'head': (798, 330), 'wolf_cowl': (798, 150), 'hair': (798, 240),
    'upper_arm_l': (676, 520),
    'forearm_l': (618, 862), 'hand_l': (520, 1052), 'sword': (516, 1180),
    'upper_arm_r': (1044, 520),
    'forearm_r': (1262, 862), 'hand_r': (1268, 1068),
    'thigh_l': (760, 1200), 'thigh_r': (960, 1200),
    'shin_l': (742, 1520), 'shin_r': (1130, 1520),
    'boot_l': (652, 1790), 'boot_r': (1244, 1790),
}

TREE = {
    'root': (None, 1), 'hip': ('root', 25), 'torso': ('root', 20),
    'pelt': ('torso', 8), 'collar': ('torso', 52), 'pelt_clasp': ('torso', 22),
    'head': ('torso', 40), 'wolf_cowl': ('head', 43),
    'hair': ('head', 54), 'upper_arm_l': ('torso', 50),
    'forearm_l': ('upper_arm_l', 60), 'hand_l': ('forearm_l', 70),
    'sword': ('hand_l', 58), 'upper_arm_r': ('torso', 51),
    'forearm_r': ('upper_arm_r', 61), 'hand_r': ('forearm_r', 71),
    'thigh_l': ('hip', 30), 'thigh_r': ('hip', 31), 'shin_l': ('thigh_l', 32),
    'shin_r': ('thigh_r', 33), 'boot_l': ('shin_l', 34), 'boot_r': ('shin_r', 35),
}

NO_SEAM = {'sword', 'wolf_cowl', 'head', 'hair'}


def polygon_mask(polygons, size):
    mask = Image.new('L', size)
    draw = ImageDraw.Draw(mask)
    for polygon in polygons:
        draw.polygon([(float(x), float(y)) for x, y in polygon], fill=255)
    return np.array(mask.filter(ImageFilter.GaussianBlur(0.4)))


def main():
    src = Image.open(BASE / f'{NAME}_Base.png').convert('RGBA')
    rgb = np.array(src).astype(np.int16)
    r, g, b = rgb[:, :, 0], rgb[:, :, 1], rgb[:, :, 2]
    background = (np.minimum(r, b) - g > 60) & (r > 100) & (b > 100)
    rgb[:, :, 3] = np.where(background, 0, 255)
    fringe = (~background) & (np.minimum(r, b) - g > 40)
    safe = (~background) & (~fringe)
    _, near = __import__('scipy.ndimage', fromlist=['x']).distance_transform_edt(
        ~safe, return_indices=True)
    rgb[fringe, :3] = rgb[near[0][fringe], near[1][fringe], :3]
    keyed = Image.fromarray(np.clip(rgb, 0, 255).astype('uint8'))
    bounds = keyed.getbbox()
    master = keyed.crop(bounds)
    master.save(BASE / f'{NAME}_Keyed.png')
    print(f'keyed master {master.size} from {bounds}')

    alpha = np.array(master)[:, :, 3]
    size = master.size
    shape = (size[1], size[0])

    masks = {}
    claimed = np.zeros(shape, dtype=bool)

    # Arms first, as tubes, so the pelt can subtract them cleanly.
    for name, polygon in ARMS:
        masks[name] = polygon_mask([polygon], size)
        claimed |= masks[name] > 128

    # Pelt is the outer fur minus the arms it wraps behind.
    pelt = polygon_mask(PELT_POLYGONS, size)
    arm_union = np.zeros(shape, dtype=bool)
    for name, _ in ARMS:
        arm_union |= masks[name] > 128
    pelt[arm_union] = 0
    masks['pelt'] = pelt
    claimed |= pelt > 128

    for name, polygons in CLAIMED:
        masks[name] = polygon_mask(polygons, size)
        claimed |= masks[name] > 128

    # Stage 2: the genuine body, split by bone midpoints.
    body = binary_opening((alpha > 0) & ~claimed, np.ones((3, 3)))
    markers = np.zeros(shape, dtype=np.int32)
    labels = {}
    for index, (name, points) in enumerate(SEEDS.items(), start=1):
        labels[index] = name
        for x, y in points:
            if body[y, x]:
                markers[y, x] = index
    region = watershed(np.zeros(shape, np.float32), markers, mask=body)
    for index, name in labels.items():
        masks[name] = np.where(region == index, 255, 0).astype(np.uint8)

    # Silhouette completion: nothing painted may be orphaned.
    order_names = [n for n in TREE if n in masks]
    coverage = np.maximum.reduce([masks[n].astype(np.int16) for n in order_names]).astype(np.uint8)
    missing = (alpha > 0) & (coverage < 240)
    nearest_distance = np.full(missing.sum(), np.inf)
    nearest_owner = np.zeros(missing.sum(), dtype=int)
    from scipy.ndimage import distance_transform_edt
    for i, name in enumerate(order_names):
        distances = distance_transform_edt(masks[name] < 128)[missing]
        closer = distances < nearest_distance
        nearest_owner[closer] = i
        nearest_distance[closer] = distances[closer]
    ys, xs = np.where(missing)

    directory = BASE / 'Parts'
    directory.mkdir(exist_ok=True)
    manifest = {'name': NAME, 'master': f'{NAME}_Keyed.png',
                'master_size': list(master.size),
                'z_order_note': 'draw ascending', 'parts': {}}
    for i, name in enumerate(order_names):
        mask = masks[name].astype(np.uint8).copy()
        mine = nearest_owner == i
        mask[ys[mine], xs[mine]] = 255
        if name not in NO_SEAM:
            mask = np.array(Image.fromarray(mask).filter(ImageFilter.MaxFilter(13)))
            for blocker in NO_SEAM:
                mask[masks[blocker] > 128] = 0
        alpha_part = np.minimum(mask, alpha)
        image = master.copy()
        image.putalpha(Image.fromarray(alpha_part))
        box = image.getbbox()
        assert box, f'{name} is empty'
        cropped = image.crop(box)
        path = directory / f'wolfskin_{name}.png'
        cropped.save(path)
        write_import(str(path.relative_to(ROOT)))
        joint = JOINTS[name]
        parent, z = TREE[name]
        manifest['parts'][name] = {
            'image': 'Parts/' + path.name, 'parent': parent, 'z': z,
            'size': list(cropped.size),
            'pivot': [joint[0] - box[0], joint[1] - box[1]],
            'joint_in_master': [int(joint[0]), int(joint[1])],
        }
    # MutantRig only creates bones for parts, so a parent that is not a part
    # aborts the whole build at runtime. Fail here instead of in the engine.
    for part_name, part in manifest['parts'].items():
        if part['parent'] is not None:
            # 'root' is created by MutantRig itself, so it is a legal parent.
            assert part['parent'] == 'root' or part['parent'] in manifest['parts'], (
                f'{part_name} parented to non-part {part["parent"]}')
    (BASE / f'{NAME}_Rig.json').write_text(json.dumps(manifest, indent=2) + '\n')
    print(f'{len(order_names)} parts written')


if __name__ == '__main__':
    main()
