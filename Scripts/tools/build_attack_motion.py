#!/usr/bin/env python3
"""Attack-only authoring pass. Leaves idle/hurt/personality/defeat and art intact.
Run after either base-rig builder. No damage/mana/status rules are authored here.
"""
import copy
import json
import numpy as np
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def b(angle=0, move=None, scale=None):
    out = {'angle': angle}
    if move is not None: out['move'] = move
    if scale is not None: out['scale'] = scale
    return out


def p(frame, **bones):
    return {'frame': frame, 'bones': bones}


def move(label, gene, delivery, frames, impact, poses, socket, tip, release=None, **extra):
    return dict(label=label, gene=gene, delivery=delivery, frames=frames, fps=24,
                impact=impact, release=release if release is not None else impact,
                loop=False, interpolation="linear", poses=poses, socket=socket, tip=tip, **extra)


def main():
    dragon = {
        'attack_prism': move('Sovereign’s Cleave', 'Prism', 'melee', 44, 20, [
            p(0),
            p(7, torso=b(6,[12,14]), head=b(-5), shoulder_l=b(14), upper_arm_l=b(16), forearm_l=b(20), hand_l=b(5), tail_base=b(-8), tail_tip=b(12)),
            p(14, torso=b(8,[18,20]), head=b(-8), shoulder_l=b(28), upper_arm_l=b(26), forearm_l=b(49), hand_l=b(14), shoulder_r=b(-8), forearm_r=b(-12), tail_base=b(-12),tail_tip=b(18)),
            p(17, torso=b(7,[15,15]), head=b(-7), shoulder_l=b(26), upper_arm_l=b(25), forearm_l=b(46), hand_l=b(12), tail_base=b(-10), tail_tip=b(15)),
            p(20, torso=b(-14,[-25,5]), head=b(8), shoulder_l=b(5), upper_arm_l=b(18), forearm_l=b(25), hand_l=b(7), shoulder_r=b(8), forearm_r=b(10), tail_base=b(10),tail_tip=b(-15)),
            p(23, torso=b(-20,[-32,15]), head=b(12), shoulder_l=b(-10), upper_arm_l=b(-5),forearm_l=b(5),hand_l=b(0),tail_base=b(14),tail_tip=b(-20)),
            p(28, torso=b(-15,[-18,10]), head=b(9), shoulder_l=b(-8), upper_arm_l=b(-3),forearm_l=b(2),tail_base=b(9),tail_tip=b(-12)),
            p(36,torso=b(3,[6,4]),head=b(-2),forearm_l=b(12),tail_base=b(-5),tail_tip=b(6)),p(44)
        ], 'sword', [-330,300], equipment='sword', travel_start=14, recover=28, trail_start=17, trail_end=26),
        'attack_umbra': move('Voidflame Breath', 'Umbra', 'ranged', 64, 32, [
            p(0),p(8,torso=b(4,[10,8]),head=b(-9),forearm_r=b(-10),tail_base=b(-5)),
            p(18,torso=b(8,[20,10],[1.025,1.025]),head=b(12),forearm_r=b(-18),hand_r=b(-10),tail_base=b(-10),tail_tip=b(16)),
            p(24,torso=b(-9,[-18,0]),head=b(-13),forearm_r=b(-10),tail_base=b(9),tail_tip=b(-12)),
            p(32,torso=b(-7,[-15,2]),head=b(-10),forearm_r=b(-8),tail_base=b(7),tail_tip=b(-9)),
            p(39,torso=b(-9,[-20,4]),head=b(-12),forearm_r=b(-11),tail_base=b(10),tail_tip=b(-13)),
            p(44,torso=b(-6,[-12,3]),head=b(-8),tail_base=b(6),tail_tip=b(-9)),
            p(53,torso=b(3,[7,4]),head=b(5),tail_base=b(-4),tail_tip=b(7)),p(64)
        ], 'head', [-108,-45], release=24, sustain_end=44, travel_start=0,recover=48),
        'attack_aether': move('Aetherfall Execution', 'Aether', 'leap', 62, 36, [
            p(0),p(10,torso=b(7,[8,38],[1.03,.95]),hip=b(0,[0,24]),head=b(-8),forearm_l=b(-12),tail_base=b(-8),tail_tip=b(12)),
            p(17,root=b(0,[0,-18]),torso=b(-5,[0,-18]),head=b(5),shoulder_l=b(18),upper_arm_l=b(30),forearm_l=b(40),hand_l=b(15),thigh_l=b(-15),shin_l=b(24),boot_l=b(-9),thigh_r=b(12),shin_r=b(-20),boot_r=b(8),tail_base=b(12),tail_tip=b(-18)),
            p(27,torso=b(-10,[-5,-12]),head=b(7),shoulder_l=b(24),upper_arm_l=b(34),forearm_l=b(50),hand_l=b(12),thigh_l=b(-20),shin_l=b(35),boot_l=b(-15),thigh_r=b(18),shin_r=b(-29),boot_r=b(11),tail_base=b(16),tail_tip=b(-22)),
            p(32,torso=b(-14,[-15,0]),head=b(9),shoulder_l=b(16),upper_arm_l=b(18),forearm_l=b(34),hand_l=b(10),thigh_l=b(-10),shin_l=b(18),thigh_r=b(9),shin_r=b(-16),tail_base=b(10)),
            p(36,torso=b(-18,[-20,30],[1.04,.96]),head=b(11),shoulder_l=b(-5),upper_arm_l=b(5),forearm_l=b(0),hand_l=b(-6),hip=b(0,[0,18]),tail_base=b(-12),tail_tip=b(18)),
            p(40,torso=b(-12,[-10,22]),head=b(7),forearm_l=b(-8),hip=b(0,[0,12]),tail_base=b(-8),tail_tip=b(12)),
            p(49,torso=b(4,[4,7]),head=b(-3),forearm_l=b(12),tail_base=b(5),tail_tip=b(-8)),p(62)
        ], 'sword', [-330,300], equipment='sword',travel_start=10,apex=27,recover=43,trail_start=30,trail_end=40),
        'attack_terra': move('Faultbreaker', 'Terra', 'ground_wave', 58, 34, [
            p(0),p(8,torso=b(5,[8,12]),head=b(-5),shoulder_l=b(15),upper_arm_l=b(20),forearm_l=b(28),hand_l=b(10),tail_base=b(-7)),
            p(18,torso=b(8,[10,8]),head=b(-7),shoulder_l=b(28),upper_arm_l=b(30),forearm_l=b(50),hand_l=b(18),forearm_r=b(-18),tail_base=b(-12),tail_tip=b(16)),
            p(22,torso=b(7,[7,12]),head=b(-7),shoulder_l=b(26),upper_arm_l=b(27),forearm_l=b(48),hand_l=b(14),tail_base=b(-10)),
            p(26,torso=b(-20,[-16,35],[1.03,.96]),head=b(14),shoulder_l=b(-8),upper_arm_l=b(-10),forearm_l=b(-10),hand_l=b(-8),hip=b(0,[0,15]),tail_base=b(12),tail_tip=b(-18)),
            p(34,torso=b(-17,[-12,32]),head=b(11),shoulder_l=b(-7),upper_arm_l=b(-8),forearm_l=b(-8),hand_l=b(-6),hip=b(0,[0,12]),tail_base=b(9),tail_tip=b(-13)),
            p(41,torso=b(-8,[-8,14]),head=b(5),forearm_l=b(-5),hip=b(0,[0,6]),tail_base=b(5),tail_tip=b(-8)),
            p(49,torso=b(3,[4,4]),head=b(-2),forearm_l=b(10),tail_base=b(-4)),p(58)
        ], 'sword',[-330,300],release=26,equipment='sword',travel_start=0,recover=42,trail_start=23,trail_end=30),
    }
    for pose in dragon['attack_umbra']['poses']:
        frame=pose['frame']
        pose['bones']['jaw']=b(-26 if 24 <= frame <= 44 else -8 if frame in [18,53] else 0)
    cheese = {
        'attack_mecha': move('Reactor Knuckle','Mecha','melee',36,17,[
            p(0),p(5,torso=b(-5,[-45,20]),head=b(5),shoulder_r=b(12),upper_arm_r=b(16),forearm_r=b(25),fist_r=b(-15),forearm_l=b(-24),cape=b(9)),
            p(11,torso=b(-9,[-75,35],[1.025,.97]),head=b(8),shoulder_r=b(20),upper_arm_r=b(22),forearm_r=b(35),fist_r=b(-22),forearm_l=b(-35),cape=b(15)),
            p(14,torso=b(-8,[-65,28]),head=b(7),shoulder_r=b(18),upper_arm_r=b(20),forearm_r=b(32),fist_r=b(-20),forearm_l=b(-32),cape=b(12)),
            p(17,torso=b(9,[52,-16],[1.025,1.01]),head=b(-8),shoulder_r=b(-16),upper_arm_r=b(-28),forearm_r=b(-34),fist_r=b(20,[20,0],[1.065,1.065]),forearm_l=b(-38),cape=b(-18)),
            p(20,torso=b(12,[68,-4]),head=b(-10),shoulder_r=b(-18),upper_arm_r=b(-30),forearm_r=b(-32),fist_r=b(18,[25,0]),forearm_l=b(-30),cape=b(-23)),
            p(26,torso=b(4,[18,10]),head=b(-3),shoulder_r=b(-5),upper_arm_r=b(-8),forearm_r=b(-12),fist_r=b(6),cape=b(12)),
            p(31,torso=b(-2,[-10,5]),head=b(2),cape=b(-5)),p(36)
        ],'fist_r',[300,140],travel_start=11,recover=23,trail_start=14,trail_end=22),
        'attack_terra': move('Rindquake','Terra','ground_wave',52,30,[
            p(0),p(7,torso=b(-2,[0,12]),head=b(4),shoulder_l=b(5),shoulder_r=b(-5),upper_arm_l=b(15),upper_arm_r=b(-15),forearm_l=b(25),forearm_r=b(-25),cape=b(8)),
            p(17,torso=b(-5,[-14,-20],[1.025,1.02]),head=b(6),shoulder_l=b(15),shoulder_r=b(-15),upper_arm_l=b(32),upper_arm_r=b(-32),forearm_l=b(55),forearm_r=b(-55),fist_l=b(-12),fist_r=b(12),cape=b(-12)),
            p(20,torso=b(-4,[-8,-16]),head=b(5),shoulder_l=b(14),shoulder_r=b(-14),upper_arm_l=b(30),upper_arm_r=b(-30),forearm_l=b(52),forearm_r=b(-52),cape=b(-10)),
            p(24,torso=b(0,[0,110],[1.04,.94]),head=b(-8),shoulder_l=b(-8),shoulder_r=b(8),upper_arm_l=b(-8),upper_arm_r=b(8),forearm_l=b(-15),forearm_r=b(15),fist_l=b(8),fist_r=b(-8),hip=b(0,[0,40]),cape=b(18)),
            p(30,torso=b(0,[0,94]),head=b(-6),shoulder_l=b(-7),shoulder_r=b(7),forearm_l=b(-12),forearm_r=b(12),hip=b(0,[0,32]),cape=b(14)),
            p(37,torso=b(2,[5,42]),head=b(-2),forearm_l=b(-5),forearm_r=b(5),hip=b(0,[0,15]),cape=b(-9)),
            p(44,torso=b(-1,[0,12]),head=b(2),cape=b(6)),p(52)
        ],'fist_r',[80,100],release=24,travel_start=0,recover=36),
    }
    for folder, filename, attacks, default in [
        ('CrystallineSovereign','Sovereign_Motion.json',dragon,'attack_prism'),
        ('Cheester','Cheester_Motion.json',cheese,'attack_mecha')]:
        path=ROOT/'Assets/Mutants'/folder/filename
        data=json.loads(path.read_text())
        # Preserve the floor contact of both ankles through hip compression.
        # Aether explicitly authors folded legs in the air instead.
        rig=json.loads((path.parent/('Sovereign_Rig.json' if folder=='CrystallineSovereign' else 'Cheester_Rig.json')).read_text())
        joints={'root':np.array([rig['master_size'][0]*.5,rig['master_size'][1]],dtype=float)}
        joints.update({n:np.array(data.get('joint_overrides',{}).get(n,part['joint_in_master']),dtype=float) for n,part in rig['parts'].items()})
        for key,spec in attacks.items():
            if spec['delivery']=='leap':continue
            for pose in spec['poses']:
                channels=pose['bones']
                for side,sign in [('l',-1),('r',1)]:
                    bend=min(7,max(0,channels.get('hip',{}).get('move',[0,0])[1])*.2)
                    if bend:
                        channels['thigh_'+side]=b(sign*bend)
                        channels['shin_'+side]=b(-sign*bend*2)
                    parent=np.eye(3);angle_sum=0.
                    for name in ['root','hip','thigh_'+side,'shin_'+side]:
                        parent_name=rig['parts'][name]['parent'] if name!='root' else None
                        delta=joints[name]-joints[parent_name] if parent_name else np.zeros(2)
                        channel=channels.get(name,{})
                        delta=delta+np.array(channel.get('move',[0,0]))
                        angle=np.deg2rad(channel.get('angle',0));angle_sum+=channel.get('angle',0)
                        sx,sy=channel.get('scale',[1,1])
                        local=np.array([[np.cos(angle)*sx,-np.sin(angle)*sy,delta[0]],[np.sin(angle)*sx,np.cos(angle)*sy,delta[1]],[0,0,1.]])
                        parent=parent@local
                    name='boot_'+side
                    target=np.append(joints[name]-joints['root'],1)
                    at=(np.linalg.inv(parent)@target)[:2]-(joints[name]-joints['shin_'+side])
                    channels[name]=b(-angle_sum,[round(float(v),7) for v in at])
        if folder=='Cheester':
            from PIL import Image
            for pose in attacks['attack_terra']['poses']:
                if pose['frame'] not in [24,30]:continue
                transforms={'root':np.eye(3)}
                def matrix(name):
                    if name in transforms:return transforms[name]
                    parent_name=rig['parts'][name]['parent']
                    channel=pose['bones'].get(name,{})
                    angle=np.deg2rad(channel.get('angle',0));sx,sy=channel.get('scale',[1,1])
                    delta=joints[name]-joints[parent_name]+np.array(channel.get('move',[0,0]))
                    local=np.array([[np.cos(angle)*sx,-np.sin(angle)*sy,delta[0]],[np.sin(angle)*sx,np.cos(angle)*sy,delta[1]],[0,0,1.]])
                    transforms[name]=matrix(parent_name)@local
                    return transforms[name]
                bottoms=[]
                for fist in ['fist_l','fist_r']:
                    part=data['runtime_parts'][fist]
                    alpha=np.array(Image.open(path.parent/part['image']).convert('RGBA'))[:,:,3]
                    ys,xs=np.where(alpha>128)
                    pixels=np.stack([xs,ys],axis=0)+np.array(part['origin'])[:,None]-joints[fist][:,None]
                    points=matrix(fist)@np.vstack([pixels,np.ones(pixels.shape[1])])
                    bottoms.append(float(points[1].max()))
                pose['bones']['torso']['move'][1]-=max(bottoms)
        data['animations'].update(attacks)
        data['animations']['attack']=copy.deepcopy(attacks[default])
        data['joint_support'] = ({'shoulder_l':28,'upper_arm_l':24,'forearm_l':23,'hand_l':20,'upper_arm_r':26,'forearm_r':24,'hand_r':20,'thigh_l':28,'thigh_r':28,'shin_l':24,'shin_r':24,'head':22,'jaw':10} if folder=='CrystallineSovereign' else {})
        path.write_text(json.dumps(data,indent=2)+'\n')
    for filename in ['Data/mutants.json','Data/game_data.json']:
        path=ROOT/filename;data=json.loads(path.read_text())
        for mutant in data['mutants']:
            attacks=dragon if mutant['id']=='mutant_063' else cheese if mutant['id']=='mutant_011' else None
            if attacks is None: continue
            for contract,spec_key in zip(mutant['gene_attacks'],attacks):
                spec=attacks[spec_key]
                contract.update(name=spec['label'],animation=spec_key,delivery=spec['delivery'],status='animated')
                if spec.get('equipment'): contract['equipment']=spec['equipment']
        path.write_text(json.dumps(data,indent=2)+'\n')
    print('Authored six full-body attacks; preserved all non-attack motions and source art.')


if __name__=='__main__':main()
