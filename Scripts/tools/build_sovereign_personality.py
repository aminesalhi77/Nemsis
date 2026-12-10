#!/usr/bin/env python3
"""Author only Sovereign idle personality. Never regenerate approved attacks/art."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PATH = ROOT / 'Assets/Mutants/CrystallineSovereign/Sovereign_Motion.json'


def b(angle=0, move=None, scale=None):
    result = {'angle': angle}
    if move is not None: result['move'] = move
    if scale is not None: result['scale'] = scale
    return result


def p(frame, **bones): return {'frame': frame, 'bones': bones}


def taunt(label, poses):
    return dict(frames=72, fps=24, loop=False, interpolation='linear',
                label=label, personality=True, poses=poses)


def main():
    data = json.loads(PATH.read_text())
    motions = data['animations']
    # A measured weapon salute: raise the held blade, inspect its edge, lift the
    # chin at the opponent, then lower it with a delayed tail counter-sweep.
    motions['flex'] = taunt('The Sovereign’s Challenge', [
        p(0),
        p(10, torso=b(2,[3,-5]), head=b(-3), shoulder_l=b(5), forearm_l=b(8), tail_base=b(-3),tail_tip=b(5)),
        p(23, torso=b(3,[5,-9]),head=b(5),shoulder_l=b(13),upper_arm_l=b(17),forearm_l=b(27),hand_l=b(5),sword=b(-3),forearm_r=b(-8),tail_base=b(-7),tail_tip=b(11)),
        p(34, torso=b(3,[5,-10]),head=b(8),shoulder_l=b(13),upper_arm_l=b(17),forearm_l=b(27),hand_l=b(5),sword=b(-3),forearm_r=b(-8),tail_base=b(-5),tail_tip=b(8)),
        p(44, torso=b(-2,[-3,-8]),head=b(-8),shoulder_l=b(10),upper_arm_l=b(14),forearm_l=b(22),hand_l=b(3),forearm_r=b(-5),tail_base=b(5),tail_tip=b(-8)),
        p(58, torso=b(-1,[-1,-4]),head=b(-4),forearm_l=b(9),tail_base=b(3),tail_tip=b(-5)),p(72)
    ])
    # Proud, crown-first disdain. No muscle pose, invented wings or breath attack.
    motions['taunt_crown'] = taunt('Beneath My Crown', [
        p(0),p(12,torso=b(1,[2,-7]),head=b(-6),forearm_r=b(-5),tail_base=b(4),tail_tip=b(-6)),
        p(25,torso=b(2,[3,-13],[1.01,1.01]),head=b(-14),jaw=b(-5),shoulder_r=b(-4),upper_arm_r=b(-8),forearm_r=b(-16),hand_r=b(-8),forearm_l=b(4),tail_base=b(8),tail_tip=b(-12)),
        p(36,torso=b(2,[3,-13],[1.01,1.01]),head=b(-14),jaw=b(-7),shoulder_r=b(-4),upper_arm_r=b(-8),forearm_r=b(-16),hand_r=b(-8),forearm_l=b(4),tail_base=b(5),tail_tip=b(-7)),
        p(46,torso=b(-2,[-3,-5]),head=b(7),jaw=b(-2),forearm_r=b(-6),hand_r=b(-3),tail_base=b(-6),tail_tip=b(10)),
        p(59,torso=b(-1,[0,-2]),head=b(3),tail_base=b(-3),tail_tip=b(5)),p(72)
    ])
    # Slow predator's appraisal with a visible tail lash, anchored feet and weapon.
    motions['taunt_appraisal'] = taunt('A Worthy Opponent?', [
        p(0),p(11,torso=b(-3,[-7,3]),head=b(4),forearm_l=b(5),tail_base=b(-7),tail_tip=b(10)),
        p(24,torso=b(-5,[-13,7]),head=b(10),forearm_l=b(8),forearm_r=b(-9),hand_r=b(-5),tail_base=b(-12),tail_tip=b(18)),
        p(35,torso=b(-4,[-11,6]),head=b(6),forearm_l=b(7),forearm_r=b(-9),hand_r=b(-5),tail_base=b(12),tail_tip=b(-19)),
        p(44,torso=b(2,[4,-4]),head=b(-7),forearm_l=b(3),forearm_r=b(-4),tail_base=b(7),tail_tip=b(-12)),
        p(57,torso=b(1,[1,-2]),head=b(-3),tail_base=b(-4),tail_tip=b(7)),p(72)
    ])
    # Same public "flex" state and duration for adapter/signals/scrubbing. Only
    # AnimationPlayer's clip varies; a combat action can interrupt immediately.
    motions['flex']['variants'] = ['flex','taunt_crown','taunt_appraisal']
    PATH.write_text(json.dumps(data, indent=2, ensure_ascii=False)+'\n')
    print('Sovereign: three 3-second regal personality clips; attacks/idle/hurt/defeat untouched')


if __name__ == '__main__': main()
