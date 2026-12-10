#!/usr/bin/env python3
"""Key the reconstructed sword-bearing dragon and author overlapping rigid-part art.
The generated source is a reconstruction of the user-provided menu swordsman,
not an exact pixel extraction. Source sword is explicitly parented to hand_l.
Requires Pillow, numpy, scipy. No sprite sheets are generated.
"""
from pathlib import Path
import json
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import distance_transform_edt
from write_texture_import import write_import

ROOT = Path(__file__).resolve().parents[2]
BASE = ROOT / 'Assets/Mutants/CrystallineSovereign'


def bone(angle=0, move=None, scale=None):
    d = {'angle': angle}
    if move is not None: d['move'] = move
    if scale is not None: d['scale'] = scale
    return d


def pose(frame, **bones):
    return {'frame': frame, 'bones': bones}


def motion(frames, poses, fps=24, loop=False, impact=None, **extra):
    out = dict(frames=frames, fps=fps, loop=loop, poses=poses, **extra)
    if impact is not None: out['impact'] = impact
    return out


def main():
    src = Image.open(BASE / 'Dragon_Base.png').convert('RGBA')
    assert src.size == (896, 1200), f'Art calibration expects 896x1200, got {src.size}'
    rgb = np.array(src).astype(np.int16)
    r, g, b = rgb[:, :, 0], rgb[:, :, 1], rgb[:, :, 2]
    background = (np.minimum(r, b) - g > 100) & (r > 110) & (b > 110) & (g < 100)
    rgb[:, :, 3] = np.where(background, 0, 255)
    # Despill only strong near-background fringe, not purple scales/crystals.
    fringe = (~background) & (np.minimum(r, b) - g > 65)
    safe = (~background) & (~fringe)
    _, near = distance_transform_edt(~safe, return_indices=True)
    rgb[fringe, :3] = rgb[near[0][fringe], near[1][fringe], :3]
    keyed = Image.fromarray(np.clip(rgb, 0, 255).astype('uint8'))
    bounds = keyed.getbbox()
    master = keyed.crop(bounds)
    master.save(BASE / 'Sovereign_Keyed.png')
    origin = np.array(bounds[:2])
    # name: parent, absolute source joint, absolute draw order, anatomical mask.
    specs = {
        'torso': ('root', (462, 480), 20, [(366,315),(495,315),(570,417),(573,615),(526,690),(388,680),(357,560)]),
        'hip': ('root', (470, 680), 25, [(375,590),(566,590),(610,749),(566,831),(510,1045),(471,971),(454,822),(371,785)]),
        'head': ('torso', (427, 314), 45, [(270,50),(500,50),(499,216),(466,283),(435,318),(382,344),(367,315),(350,290),(348,269),(279,300)]),
        'jaw': ('head', (377, 261), 44, [(301,244),(318,258),(329,266),(349,253),(374,248),(385,255),(380,270),(350,272),(328,291),(313,276)]),
        'tail_base': ('hip', (590, 719), 5, [(570,604),(724,637),(843,770),(861,875),(773,971),(693,940),(747,852),(687,789),(582,787)]),
        'tail_tip': ('tail_base', (786, 872), 6, [(738,825),(854,860),(822,949),(734,1009),(637,1024),(493,1061),(534,984),(657,949),(718,900)]),
        'shoulder_l': ('torso', (403, 407), 34, [(356,330),(448,342),(467,426),(415,496),(346,462)]),
        'upper_arm_l': ('shoulder_l', (394, 454), 35, [(347,396),(446,417),(443,509),(375,568),(324,531)]),
        'forearm_l': ('upper_arm_l', (355, 535), 50, [(342,470),(388,506),(401,584),(388,657),(333,688),(286,625),(289,546)]),
        'hand_l': ('forearm_l', (358, 661), 65, [(328,610),(388,617),(419,668),(391,715),(332,705),(315,661)]),
        'sword': ('hand_l', (370, 666), 56, [(299,533),(326,562),(345,644),(355,667),(379,669),(425,602),(471,559),(456,639),(430,677),(370,726),(349,745),(349,825),(300,844),(282,837),(244,875),(221,872),(194,902),(190,915),(148,945),(23,1009),(58,916),(128,783),(188,753),(215,721),(249,619),(266,592)]),
        'shoulder_r': ('torso', (542, 405), 55, [(479,270),(564,49),(609,167),(707,67),(677,232),(736,191),(703,332),(674,412),(580,439),(510,398)]),
        'upper_arm_r': ('shoulder_r', (576, 445), 40, [(524,399),(628,397),(654,490),(602,558),(535,525)]),
        'forearm_r': ('upper_arm_r', (593, 527), 58, [(565,457),(678,423),(712,475),(679,566),(645,644),(566,667),(544,585)]),
        'hand_r': ('forearm_r', (588, 643), 66, [(550,603),(628,600),(651,681),(616,743),(573,726),(533,672)]),
        'thigh_l': ('hip', (420, 747), 30, [(374,678),(485,697),(502,792),(467,910),(386,936),(347,854)]),
        'shin_l': ('thigh_l', (418, 893), 31, [(361,838),(468,836),(476,964),(439,1055),(346,1056),(351,955)]),
        'boot_l': ('shin_l', (402, 1039), 33, [(344,999),(444,1007),(495,1083),(477,1127),(251,1127),(250,1066)]),
        'thigh_r': ('hip', (527, 755), 32, [(480,685),(586,688),(645,806),(657,917),(576,952),(513,869)]),
        'shin_r': ('thigh_r', (615, 900), 33, [(566,843),(667,845),(704,979),(696,1067),(588,1074),(567,960)]),
        'boot_r': ('shin_r', (656, 1067), 34, [(587,1012),(707,1010),(763,1126),(737,1174),(574,1174),(564,1097)]),
    }
    masks = {}
    for name, (_, _, _, polygon) in specs.items():
        mask = Image.new('L', src.size)
        ImageDraw.Draw(mask).polygon(polygon, fill=255)
        masks[name] = np.array(mask.filter(ImageFilter.GaussianBlur(0.45)))
    # Partition visible anatomical paint before adding narrow seam support.
    # Broad masks must not leave entire duplicate arms in the chest or legs in
    # the hip; moving those would ghost under an otherwise attached limb.
    order = ['sword', 'jaw', 'head', 'shoulder_r', 'hand_l', 'hand_r', 'forearm_l',
             'forearm_r', 'shoulder_l', 'upper_arm_l', 'upper_arm_r',
             'boot_l', 'boot_r', 'shin_l', 'shin_r', 'thigh_l', 'thigh_r',
             'torso', 'hip', 'tail_base', 'tail_tip']
    occupied = np.zeros((src.height, src.width), dtype=bool)
    for name in order:
        region = masks[name] > 128
        masks[name][occupied] = 0
        occupied |= region
    # Complete a neutral silhouette without deleting claws/spikes missed by masks.
    coverage = np.maximum.reduce(list(masks.values()))
    missing = (rgb[:, :, 3] > 0) & (coverage < 240)
    nearest_distance = np.full(missing.sum(), np.inf)
    nearest_owner = np.zeros(missing.sum(), dtype=int)
    for i, mask in enumerate(masks.values()):
        distances = distance_transform_edt(mask < 128)[missing]
        closer = distances < nearest_distance
        nearest_owner[closer] = i
        nearest_distance[closer] = distances[closer]
    ys, xs = np.where(missing)
    directory = BASE / 'Parts'
    directory.mkdir(exist_ok=True)
    manifest = {'name': 'CrystallineSovereign', 'master': 'Sovereign_Keyed.png',
                'master_size': list(master.size), 'z_order_note': 'draw ascending', 'parts': {}}
    for i, (name, (parent, joint, z, _)) in enumerate(specs.items()):
        mask = masks[name].copy()
        mine = nearest_owner == i
        mask[ys[mine], xs[mine]] = 255
        # Six-pixel seam support, not broad duplicated neighbouring anatomy.
        if name not in ['sword', 'jaw', 'head']:
            mask = np.array(Image.fromarray(mask).filter(ImageFilter.MaxFilter(13)))
            mask[(masks['sword'] > 128) | (masks['head'] > 128) | (masks['jaw'] > 128)] = 0
        alpha = np.minimum(mask, np.array(keyed)[:, :, 3])
        image = keyed.copy()
        image.putalpha(Image.fromarray(alpha))
        box = image.getbbox()
        cropped = image.crop(box)
        path = directory / f'sovereign_{name}.png'
        cropped.save(path)
        write_import(str(path.relative_to(ROOT)))
        manifest['parts'][name] = {
            'image': 'Parts/' + path.name, 'parent': parent, 'z': z,
            'size': list(cropped.size), 'pivot': [joint[0]-box[0], joint[1]-box[1]],
            'joint_in_master': (np.array(joint)-origin).tolist(),
        }
    (BASE / 'Sovereign_Rig.json').write_text(json.dumps(manifest, indent=2)+'\n')
    idle = motion(48, [pose(0), pose(12, torso=bone(-0.4,[0,-3],[1.004,1.006]), head=bone(0.6),
               tail_base=bone(-1.5), tail_tip=bone(2), forearm_l=bone(0.5)),
               pose(24, torso=bone(0.4,[0,-6],[1.008,1.01]), head=bone(-0.6), tail_base=bone(1.5),tail_tip=bone(-2)),
               pose(36, torso=bone(0,[0,-2]),head=bone(0.3),tail_tip=bone(1)),pose(48)], fps=16,loop=True)
    prism = motion(24, [pose(0), pose(6,torso=bone(2,[10,5]),head=bone(-2),upper_arm_l=bone(-12),forearm_l=bone(-14),hand_l=bone(-4)),
        pose(11,torso=bone(-3,[-12,-3]),head=bone(2),upper_arm_l=bone(14),forearm_l=bone(28),hand_l=bone(10),sword=bone(8),tail_tip=bone(-4)),
        pose(13,torso=bone(-2,[-8,0]),upper_arm_l=bone(12),forearm_l=bone(22),hand_l=bone(8),sword=bone(5)),
        pose(18,torso=bone(1,[3,2]),forearm_l=bone(6),tail_tip=bone(3)),pose(24)], impact=11,
        gene='Prism',equipment='sword',label='Prismatic Cleave',delivery='melee')
    umbra = motion(30,[pose(0),pose(8,torso=bone(2,[5,7]),head=bone(-3),forearm_r=bone(-9),hand_r=bone(-8)),
        pose(15,torso=bone(-2,[-8,0]),head=bone(2),upper_arm_r=bone(12),forearm_r=bone(20),hand_r=bone(8),tail_base=bone(-3)),
        pose(19,torso=bone(-1,[-4,1]),forearm_r=bone(13),hand_r=bone(4)),pose(30)],impact=15,
        gene='Umbra',label='Umbral Lance',delivery='ranged',effect='umbra_bolt')
    aether = motion(36,[pose(0),pose(8,root=bone(0,[0,12]),torso=bone(2,[4,4]),head=bone(-3),tail_tip=bone(4)),
        pose(16,root=bone(-2,[-18,-80]),torso=bone(-2),head=bone(2),upper_arm_l=bone(-10),forearm_l=bone(-16),sword=bone(-4),tail_base=bone(-4)),
        pose(22,root=bone(2,[-30,-30]),torso=bone(-2,[-5,2]),upper_arm_l=bone(14),forearm_l=bone(30),hand_l=bone(8),sword=bone(6)),
        pose(26,root=bone(0,[-10,8]),torso=bone(2,[0,5]),forearm_l=bone(10),tail_tip=bone(-5)),pose(36)],impact=22,
        gene='Aether',equipment='sword',label='Aetherbound Descent',delivery='leap')
    terra = motion(32,[pose(0),pose(8,torso=bone(3,[7,10]),head=bone(-3),upper_arm_l=bone(-8),forearm_l=bone(-10),hand_l=bone(-3)),
        pose(17,root=bone(0,[-12,0]),torso=bone(-3,[-8,13]),head=bone(3),upper_arm_l=bone(8),forearm_l=bone(16),hand_l=bone(5),sword=bone(4)),
        pose(21,torso=bone(-1,[-4,8]),forearm_l=bone(10),sword=bone(2),tail_tip=bone(4)),pose(32)],impact=17,
        gene='Terra',equipment='sword',label='Faultline Strike',delivery='ground_wave',effect='terra_wave')
    hurt = motion(12,[pose(0),pose(3,torso=bone(3,[9,5]),head=bone(-4),forearm_l=bone(-5),tail_tip=bone(4)),
                           pose(7,torso=bone(-1,[-2,2]),head=bone(2)),pose(12)])
    defeat = motion(52,[pose(0),pose(8,torso=bone(3,[8,9]),head=bone(5),forearm_l=bone(-9)),
          pose(17,root=bone(-2,[0,8]),torso=bone(4,[5,13]),head=bone(7),tail_tip=bone(5)),
          pose(25,root=bone(-4,[0,12]),torso=bone(5,[2,15]),head=bone(8),forearm_l=bone(-6)),
          pose(52,root=bone(-4,[0,12]),torso=bone(5,[2,15]),head=bone(8),forearm_l=bone(-6))],
          breakup={'frame':25,'seed':1563,'spread_limit':0.14,'pile':True})
    personality = motion(64,[pose(0),pose(12,torso=bone(-1,[0,-5]),head=bone(-4),tail_base=bone(3),tail_tip=bone(-4)),
         pose(28,torso=bone(-1,[0,-8],[1.012,1.01]),head=bone(-7),forearm_l=bone(-3),tail_base=bone(-3),tail_tip=bone(5)),
         pose(42,torso=bone(1,[0,-4]),head=bone(2),tail_base=bone(2),tail_tip=bone(-3)),pose(64)],
         label='Crown of the Sovereign',personality=True)
    motions = {'version':1,'native_faces_left':True,'animations':{
        'idle':idle,'attack':prism,'attack_prism':prism,'attack_umbra':umbra,'attack_aether':aether,
        'attack_terra':terra,'hurt':hurt,'defeat':defeat,'flex':personality}}
    (BASE/'Sovereign_Motion.json').write_text(json.dumps(motions,indent=2)+'\n')
    for path in [BASE/'Dragon_Base.png',BASE/'Sovereign_Keyed.png']: write_import(str(path.relative_to(ROOT)))
    print(f'Sovereign: {len(specs)} bones including sword bound to hand_l; {master.size}; four gene motion studies')


if __name__ == '__main__': main()
