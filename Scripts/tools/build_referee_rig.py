#!/usr/bin/env python3
"""Prepare the approved referee as native Skeleton2D-weighted meshes.

Original pixels remain archived under references/. Rider skin stays continuous
(no sliced elbow/coat gaps). Deck and thruster are independent layers. Boots are
100% deck weighted, so the approved, partly occluded deck needs no invented paint.
Pillow/numpy/scipy required. This is asset preparation, NOT graphical signoff.
"""
from pathlib import Path
import json
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, gaussian_filter
from write_texture_import import write_import

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT/'references/referee-approved-separated-master.png'
OUT = ROOT/'Assets/Characters/Referee'
PAD = 16
# Absolute source-space pivots. Rider pelvis and both feet ultimately ride deck.
BONES = {
    'deck': ('root', (512, 810)),
    'pelvis': ('deck', (480, 408)),
    'chest': ('pelvis', (492, 290)),
    'head': ('chest', (507, 167)),
    'mic_upper': ('chest', (431, 233)),
    'mic_forearm': ('mic_upper', (365, 289)),
    'mic_hand': ('mic_forearm', (389, 214)),
    'free_upper': ('chest', (590, 229)),
    'free_forearm': ('free_upper', (654, 313)),
    'free_hand': ('free_forearm', (743, 285)),
    'coat_left': ('pelvis', (449, 399)),
    'coat_center': ('pelvis', (481, 420)),
    'coat_right': ('pelvis', (521, 402)),
}
# These classify skin weights, not hard image cuts. Blur produces smooth joints.
ZONES = [
    ('chest', [(415,184),(574,175),(623,234),(570,309),(554,365),(528,431),(438,435),(414,352)]),
    ('coat_center', [(435,397),(520,403),(567,655),(421,670)]),
    ('coat_left', [(425,364),(464,388),(469,603),(399,681),(333,730),(273,649),(308,523)]),
    ('coat_right', [(505,379),(552,359),(665,482),(755,572),(760,648),(704,741),(558,685),(514,584)]),
    ('free_upper', [(574,218),(617,225),(664,280),(665,324),(634,337),(585,282)]),
    ('free_forearm', [(644,282),(688,276),(734,263),(757,288),(738,328),(685,354),(645,334)]),
    ('free_hand', [(725,270),(756,236),(775,215),(795,217),(785,242),(842,234),(850,265),(806,294),(747,308)]),
    ('mic_upper', [(414,218),(441,242),(422,289),(388,322),(350,328),(335,304),(370,279)]),
    ('mic_forearm', [(332,276),(347,236),(371,208),(409,224),(399,257),(383,286),(383,311),(352,310)]),
    ('mic_hand', [(345,222),(369,184),(400,160),(427,137),(455,140),(474,157),(473,177),(443,198),(415,217),(403,241),(376,250)]),
    ('head', [(461,36),(563,36),(577,127),(559,161),(527,189),(499,186),(469,163),(453,131)]),
    # Both visible boots are attached to the deck, never the breathing torso.
    ('deck', [(402,638),(482,647),(491,707),(486,770),(448,794),(374,795),(369,778),(409,733)]),
    ('deck', [(571,643),(631,647),(640,725),(657,787),(649,812),(592,812),(575,785),(576,739)]),
]


def mask_polygon(points):
    im = Image.new('L', (1024,1024))
    ImageDraw.Draw(im).polygon(points, fill=255)
    return np.array(im)>0


def save_png(name, rgba):
    # Transparent padding prevents edge clipping/filter fringes.
    im = Image.fromarray(rgba).convert('RGBA')
    padded = Image.new('RGBA', (1056,1056))
    padded.alpha_composite(im,(PAD,PAD))
    path = OUT/(name+'.png')
    padded.save(path)
    write_import(str(path.relative_to(ROOT)))


def mesh_for(alpha, owner_weights, bone_names, step=16):
    # A shared grid is kept for all vertices; only occupied cell triangles draw.
    ys,xs=np.where(alpha>0)
    x0=max(0,(int(xs.min())//step)*step-step)
    y0=max(0,(int(ys.min())//step)*step-step)
    x1=min(1024,((int(xs.max())//step)+2)*step)
    y1=min(1024,((int(ys.max())//step)+2)*step)
    xx=list(range(x0,x1+1,step)); yy=list(range(y0,y1+1,step))
    points=[[x+PAD,y+PAD] for y in yy for x in xx]
    polys=[]
    for row,y in enumerate(yy[:-1]):
        for col,x in enumerate(xx[:-1]):
            if not alpha[y:min(y+step+1,1024),x:min(x+step+1,1024)].any(): continue
            i=row*len(xx)+col
            polys.extend([[i,i+1,i+len(xx)+1],[i,i+len(xx)+1,i+len(xx)]])
    weights={name:[] for name in bone_names}
    for x,y in [[p[0]-PAD,p[1]-PAD] for p in points]:
        w=owner_weights[min(y,1023),min(x,1023)].copy()
        # Godot uses at most four influences per vertex.
        keep=np.argsort(w)[-4:]; drop=np.ones(len(w),dtype=bool);drop[keep]=False
        w[drop]=0
        w/=max(1e-9,w.sum())
        for i,name in enumerate(bone_names):weights[name].append(round(float(w[i]),7))
    return dict(vertices=points,triangles=polys,weights=weights)


def main():
    OUT.mkdir(parents=True,exist_ok=True)
    source=np.array(Image.open(SOURCE).convert('RGBA'))
    assert source.shape==(1024,1024,4)
    rgba=source.copy();rgb=rgba[:,:,:3].astype(float)
    mag=(np.minimum(rgb[:,:,0],rgb[:,:,2])-rgb[:,:,1]>55)&(rgb[:,:,0]>125)&(rgb[:,:,2]>125)
    rgba[mag,3]=0
    # Despill surviving weaker fringe using nearest non-magenta solid source.
    spill=(np.minimum(rgb[:,:,0],rgb[:,:,2])-rgb[:,:,1]>22)&(rgba[:,:,3]>0)
    safe=(rgba[:,:,3]>160)&~spill
    _,near=distance_transform_edt(~safe,return_indices=True)
    rgba[spill,:3]=rgba[near[0][spill],near[1][spill],:3]
    rgba[rgba[:,:,3]==0,:3]=0
    save_png('Referee_Clean',rgba)
    # Visible top-deck outline, excluding the two boots in front of it.
    deck=np.indices((1024,1024))[0]>=729
    boot_l=mask_polygon(ZONES[-2][1]); boot_r=mask_polygon(ZONES[-1][1])
    deck&=~(boot_l|boot_r)
    hull=rgba.copy();hull[~deck,3]=0;hull[hull[:,:,3]==0,:3]=0
    rider=rgba.copy();rider[deck,3]=0;rider[rider[:,:,3]==0,:3]=0
    # Underside thruster light is independently pulsed, no new VFX silhouette.
    y,x=np.mgrid[:1024,:1024]
    glow=deck&(y>945)&(rgba[:,:,2].astype(int)>rgba[:,:,0].astype(int)+24)&(rgba[:,:,1]>65)
    thruster=hull.copy();thruster[~glow,3]=0;thruster[thruster[:,:,3]==0,:3]=0
    hull[glow,3]=0;hull[hull[:,:,3]==0,:3]=0
    save_png('Referee_Rider',rider)
    save_png('Referee_Deck',hull)
    save_png('Referee_Thruster',thruster)
    names=list(BONES)
    owner=np.full((1024,1024),names.index('pelvis'),dtype=np.int16)
    for name,polygon in ZONES: owner[mask_polygon(polygon)]=names.index(name)
    # Transparent mesh border vertices follow the nearest visible anatomy,
    # not a default pelvis. Otherwise an extended fingertip can fold its cell.
    transparent=rider[:,:,3]==0
    _,nearest=distance_transform_edt(transparent,return_indices=True)
    owner[transparent]=owner[nearest[0][transparent],nearest[1][transparent]]
    w=np.stack([gaussian_filter((owner==i).astype(float),12) for i in range(len(names))],axis=2)
    # Hard lock sole zones + surrounding mesh vertices; no blended chest on feet.
    sole_lock=(boot_l|boot_r)&(y>=688)
    from scipy.ndimage import binary_dilation
    sole_lock=binary_dilation(sole_lock,iterations=20)
    w[sole_lock]=0; w[sole_lock,names.index('deck')]=1
    deck_w=np.zeros_like(w);deck_w[:,:,names.index('deck')]=1
    bounds=Image.fromarray(rgba).getbbox()
    origin=[512+PAD,1008+PAD]
    rig=dict(schema=1,source='res://references/referee-approved-separated-master.png',master_size=[1056,1056],origin=origin,visible_bounds=[v+PAD for v in bounds],
             bones={name:dict(parent=parent,joint=[p[0]+PAD,p[1]+PAD]) for name,(parent,p) in BONES.items()},
             layers={})
    for name,img,weights,step in [('deck',hull,deck_w,24),('rider',rider,w,16),('thruster',thruster,deck_w,24)]:
        spec=mesh_for(img[:,:,3],weights,names,step)
        spec['texture']='Referee_'+name.title()+'.png'
        rig['layers'][name]=spec
    # Exact alpha partition proves no lost/duplicated source regions at bind.
    alpha_sum=rider[:,:,3].astype(int)+hull[:,:,3].astype(int)+thruster[:,:,3].astype(int)
    assert np.array_equal(alpha_sum,rgba[:,:,3])
    rig['authoring']={'method':'continuous weighted Polygon2D skin; separate deck/thruster',
                      'fringe_pixels_removed':int(((source[:,:,3]>0)&(rgba[:,:,3]==0)).sum()),
                      'boot_contacts':[[432+PAD,777+PAD],[614+PAD,790+PAD]],
                      'rest_alpha_partition_exact':True}
    (OUT/'Referee_Rig.json').write_text(json.dumps(rig,separators=(',',':'))+'\n')
    # Authored four-second idle. Angles are degrees, moves source-space pixels.
    # Feet are not in the breathing chain: only the deck/root can move them.
    poses = [
        (0, {}),
        (24, {'root':{'move':[0,-7]}, 'deck':{'angle':-0.65},
              'pelvis':{'angle':0.65}, 'chest':{'move':[1,-7],'angle':1.1},
              'head':{'angle':-2.8}, 'mic_upper':{'angle':-1.5},
              'mic_forearm':{'angle':2}, 'mic_hand':{'angle':-1},
              'free_upper':{'angle':-4.0}, 'free_forearm':{'angle':-7.5},
              'free_hand':{'angle':4.5}, 'coat_left':{'angle':2.2},
              'coat_center':{'angle':-0.5}, 'coat_right':{'angle':-2.4}}),
        (48, {'root':{'move':[0,0]}, 'deck':{'angle':0.3},
              'pelvis':{'angle':-0.3}, 'chest':{'move':[0,-2],'angle':-0.6},
              'head':{'angle':1.8}, 'mic_upper':{'angle':1},
              'mic_forearm':{'angle':-1.2}, 'free_upper':{'angle':1.5},
              'free_forearm':{'angle':3.5}, 'free_hand':{'angle':-2},
              'coat_left':{'angle':-0.7}, 'coat_right':{'angle':1.1}}),
        (72, {'root':{'move':[0,6]}, 'deck':{'angle':0.65},
              'pelvis':{'angle':-0.65}, 'chest':{'move':[-1,2],'angle':-1.0},
              'head':{'angle':2.6}, 'mic_upper':{'angle':1.2},
              'mic_forearm':{'angle':-1.5}, 'mic_hand':{'angle':0.8},
              'free_upper':{'angle':4.0}, 'free_forearm':{'angle':6.0},
              'free_hand':{'angle':-4.5}, 'coat_left':{'angle':-2.0},
              'coat_center':{'angle':0.5}, 'coat_right':{'angle':2.2}}),
        (96, {}),
    ]
    # Dense periodic curves avoid the robotic corner velocities of five linear
    # poses. Sample offline, clamp to authored limits; Godot uses safe linear keys.
    from scipy.interpolate import CubicSpline
    frames=list(range(0,97,3))
    dense=[{'frame':frame,'bones':{}} for frame in frames]
    for name in ['root']+list(BONES):
        for channel,width in [('angle',1),('move',2)]:
            values=[]
            for _,body in poses:
                v=body.get(name,{}).get(channel,0 if channel=='angle' else [0,0])
                values.append([v] if width==1 else v)
            v=np.array(values,dtype=float)
            curve=CubicSpline([0,24,48,72,96],v,bc_type='periodic')
            samples=np.clip(curve(frames),v.min(axis=0),v.max(axis=0))
            for spec,sample in zip(dense,samples):
                spec['bones'].setdefault(name,{})[channel]=round(float(sample[0]),6) if width==1 else np.round(sample,6).tolist()
    motion = {'schema':1, 'animations':{'watch_idle':{
        'fps':24,'frames':96,'loop':True,'interpolation':'linear',
        'authoring_poses':[{'frame':f,'bones':b} for f,b in poses],
        'poses':dense}}}
    (OUT/'Referee_Motion.json').write_text(json.dumps(motion,indent=2)+'\n')
    print('Prepared approved referee: clean RGBA + 3 weighted layers, %d bones, exact bind alpha partition'%len(BONES))
    for name,spec in rig['layers'].items():print(name,len(spec['vertices']),'vertices',len(spec['triangles']),'triangles')


if __name__=='__main__':main()
