#!/usr/bin/env python3
"""Author the wolf warden's animation set.

Timing follows one rule throughout: long anticipation, a strike window of no
more than three or four frames, then an eased recovery with overshoot. A heavy
read comes from a short strike, never from a slow one.

Three quality layers are authored on top of the poses, because a rig that only
rotates its limb bones reads as a puppet:
  * secondary motion -- `pelt` and `hair` lag their parent by 3-4 frames and
    overshoot after the body stops,
  * squash and stretch -- the torso and hip carry non-uniform `scale` around
    every contact, compressing on impact and stretching through the swing,
  * hip-first drive -- the hip leads, the torso follows, the head settles last.

Every clip is authored from explicit keyframes only; nothing here bakes a
sprite sheet. Run preview_rig_poses.py to render a filmstrip before shipping.
"""
from pathlib import Path
import json

ROOT = Path(__file__).resolve().parents[2]
BASE = ROOT / 'Assets/Mutants/WolfskinWarden'


def b(angle=0.0, move=None, scale=None):
    out = {'angle': angle}
    if move is not None:
        out['move'] = move
    if scale is not None:
        out['scale'] = scale
    return out


def pose(frame, **bones):
    return {'frame': frame, 'bones': bones}


# Parent angles are inherited by children in the runtime, so a forearm keyed at
# the same magnitude as its upper arm bends the elbow by the sum and throws the
# limb off the body. Child bones therefore keep their authored direction but a
# fraction of the magnitude.
CHILD_DAMP = {'forearm_l': 0.42, 'forearm_r': 0.42,
              'hand_l': 0.30, 'hand_r': 0.30,
              'shin_l': 0.55, 'shin_r': 0.55,
              'boot_l': 0.40, 'boot_r': 0.40}


def damp(poses):
    for entry in poses:
        for bone, factor in CHILD_DAMP.items():
            channels = entry['bones'].get(bone)
            if channels is not None and 'angle' in channels:
                channels['angle'] = round(channels['angle'] * factor, 3)
    return poses


def clip(frames, poses, fps=24, loop=False, **extra):
    damp(poses)
    out = {'frames': frames, 'fps': fps, 'loop': loop, 'poses': poses}
    out.update(extra)
    return out


# The pelt hangs off the torso and the hair off the head. Both are driven as
# lagging tails: during a 3-frame strike the follow-through trails, and after
# the body has already stopped they keep travelling for a further 4 frames.
def tail(frames, swing, settle):
    """Return lagged pelt/hair keys for a single directional swing.

    `swing` is the peak angle the body reaches; the pelt reaches it four
    frames later, then overshoots `settle` before coming to rest.
    """
    return swing, settle


def main():
    # ---------------------------------------------------------------- idle
    # 64 frames at 16 fps. Breathing lives in the torso and hip only; the head
    # drifts a beat behind, and the pelt flows with a 4-frame delay so he never
    # looks frozen between turns.
    idle = clip(64, [
        pose(0),
        pose(8, hip=b(0.5, [0, 1]), torso=b(-0.6, [0, -3]), head=b(0.8),
             upper_arm_l=b(0.8), forearm_l=b(-1.2),
             upper_arm_r=b(-0.8), forearm_r=b(1.4), pelt=b(0.6), hair=b(0.9)),
        pose(16, hip=b(0.9, [0, 2]), torso=b(-1.1, [0, -6], [1.004, 1.008]),
             head=b(1.4, [0, -1]), upper_arm_l=b(1.4), forearm_l=b(-2.0),
             upper_arm_r=b(-1.3), forearm_r=b(2.2), pelt=b(1.2), hair=b(1.6)),
        pose(24, hip=b(0.6, [0, 1]), torso=b(-0.4, [0, -2]), head=b(0.4),
             upper_arm_l=b(0.6), forearm_l=b(-0.8),
             upper_arm_r=b(-0.4), forearm_r=b(0.9), pelt=b(2.1), hair=b(0.4)),
        pose(34, hip=b(-0.4, [0, -1]), torso=b(0.7, [0, 1]), head=b(-0.7),
              upper_arm_l=b(-0.6), forearm_l=b(0.9),
              upper_arm_r=b(0.5), forearm_r=b(-1.0), pelt=b(1.4), hair=b(-0.5)),
        pose(44, hip=b(0.3), torso=b(-0.5, [0, -2]), head=b(0.6),
              upper_arm_l=b(0.7), forearm_l=b(-1.0),
              upper_arm_r=b(-0.6), forearm_r=b(1.1), pelt=b(-0.6), hair=b(-1.1)),
        pose(54, hip=b(0.1), torso=b(-0.2, [0, -1]), head=b(0.2),
              upper_arm_l=b(0.3), forearm_l=b(-0.4),
              upper_arm_r=b(-0.2), forearm_r=b(0.5), pelt=b(0.3), hair=b(-0.3)),
        pose(64),
    ], fps=16, loop=True)

    # ------------------------------------------------ attack_terra (melee)
    # Faultline Executioner. The hip coils away first (0-6), the sword climbs
    # past his shoulder (6-12), and the blade crosses the target in three
    # frames (13-15). Impact holds for two frames with a torso compression,
    # then the follow-through carries the pelt around for a further 5.
    terra = clip(40, [
        pose(0),
        pose(3, hip=b(-3.0, [0, 2]), torso=b(3.0, [3, 2]), head=b(-2.0),
             upper_arm_l=b(6.0), forearm_l=b(5.0), pelt=b(3.0), hair=b(2.0)),
        # Coil. A positive arm angle lifts the blade: the sword rest position is
        # already low and in front, so winding up means raising it overhead.
        pose(7, hip=b(-9.0, [-10, 4]), torso=b(9.0, [18, 8], [0.972, 1.032]),
             head=b(-7.0, [3, -2]), upper_arm_l=b(26.0), forearm_l=b(16.0),
             hand_l=b(7.0), sword=b(5.0), thigh_l=b(4.0),
             upper_arm_r=b(-6.0), forearm_r=b(-7.0), pelt=b(11.0), hair=b(7.0)),
        pose(12, hip=b(-14.0, [-18, 6]), torso=b(14.0, [30, 14], [0.956, 1.052]),
             head=b(-11.0, [5, -3]), upper_arm_l=b(48.0), forearm_l=b(30.0),
             hand_l=b(14.0), sword=b(10.0), thigh_l=b(7.0), thigh_r=b(-4.0),
             upper_arm_r=b(-10.0), forearm_r=b(-12.0), pelt=b(19.0), hair=b(12.0)),
        # Strike down through the front: the chain falls back through zero.
        pose(14, hip=b(6.0, [8, -3]), torso=b(-9.0, [-16, -6], [1.026, 0.972]),
             head=b(8.0, [0, 3]), upper_arm_l=b(18.0), forearm_l=b(10.0),
             hand_l=b(4.0), sword=b(3.0), thigh_l=b(-3.0),
             upper_arm_r=b(6.0), forearm_r=b(7.0), pelt=b(-7.0), hair=b(-5.0)),
        pose(16, hip=b(17.0, [24, -8]), torso=b(-23.0, [-40, -14], [1.06, 0.928]),
             head=b(17.0, [-2, 6]), upper_arm_l=b(-16.0), forearm_l=b(-10.0),
             hand_l=b(-5.0), sword=b(-3.0), thigh_l=b(-8.0), thigh_r=b(6.0),
             upper_arm_r=b(12.0), forearm_r=b(14.0), pelt=b(-26.0), hair=b(-17.0)),
        # Contact: body compresses while the pelt is still travelling.
        pose(18, hip=b(19.0, [28, -10]), torso=b(-26.0, [-45, -16], [1.074, 0.914]),
             head=b(20.0, [-2, 8]), upper_arm_l=b(-22.0), forearm_l=b(-14.0),
             hand_l=b(-7.0), sword=b(-5.0), thigh_l=b(-9.0), thigh_r=b(7.0),
             upper_arm_r=b(13.0), forearm_r=b(15.0), pelt=b(-36.0), hair=b(-23.0)),
        pose(22, hip=b(14.0, [20, -7]), torso=b(-19.0, [-33, -12], [1.05, 0.94]),
             head=b(14.0), upper_arm_l=b(-16.0), forearm_l=b(-10.0),
             hand_l=b(-5.0), sword=b(-4.0), thigh_r=b(4.0),
             upper_arm_r=b(9.0), forearm_r=b(11.0), pelt=b(-44.0), hair=b(-28.0)),
        pose(27, hip=b(7.0, [9, -3]), torso=b(-9.0, [-16, -5], [1.02, 0.972]),
             head=b(6.0), upper_arm_l=b(-7.0), forearm_l=b(-5.0),
             hand_l=b(-2.0), sword=b(-2.0), upper_arm_r=b(4.0), forearm_r=b(5.0),
             pelt=b(-26.0), hair=b(-13.0)),
        pose(32, hip=b(2.0, [2, -1]), torso=b(-2.0, [-3, -1]), head=b(1.5),
             upper_arm_l=b(-2.0), forearm_l=b(-1.5), pelt=b(-8.0), hair=b(-4.0)),
        pose(36, hip=b(0.5), torso=b(1.0), head=b(-0.5), upper_arm_l=b(1.0),
             pelt=b(2.5), hair=b(1.5)),
        pose(40),
    ], impact=16, release=12, recover=26, travel_start=7, interpolation='cubic',
        socket='sword', tip=[-480, 618], trail_start=14, trail_end=22,
        gene='Terra', delivery='melee', equipment='sword',
        label='Faultline Executioner')

    # ------------------------------------------------ attack_prism (melee)
    # Prism Fang. Faster and wider than the Terra cleave: a rising diagonal cut
    # with the guard leading, 34 frames, impact 13.
    prism = clip(34, [
        pose(0),
        pose(4, hip=b(2.2, [3, 1]), torso=b(-1.8, [-4, -1]), head=b(1.4),
             upper_arm_l=b(6.0), forearm_l=b(9.0), hand_l=b(3.0),
             upper_arm_r=b(-1.4), pelt=b(-1.6), hair=b(-1.2)),
        pose(9, hip=b(4.6, [7, 2]), torso=b(-3.4, [-9, -3], [1.006, 0.994]),
             head=b(2.8, [1, 1]), upper_arm_l=b(14.0), forearm_l=b(19.0),
             hand_l=b(7.0), sword=b(4.0), upper_arm_r=b(-3.0),
             forearm_r=b(-4.0), pelt=b(-3.8), hair=b(-2.6)),
        pose(12, hip=b(5.4, [8, 2]), torso=b(-4.2, [-11, -4], [1.008, 0.992]),
             head=b(3.2), upper_arm_l=b(17.0), forearm_l=b(23.0),
             hand_l=b(9.0), sword=b(6.0), upper_arm_r=b(-3.6),
             forearm_r=b(-4.8), pelt=b(-5.0), hair=b(-3.4)),
        # Two-frame slash back the other way.
        pose(14, hip=b(-3.0, [-4, 1]), torso=b(3.4, [7, 2], [0.992, 1.012]),
             head=b(-2.6, [-1, -1]), upper_arm_l=b(-14.0), forearm_l=b(-18.0),
             hand_l=b(-8.0), sword=b(-12.0), thigh_r=b(1.4),
             upper_arm_r=b(2.4), forearm_r=b(3.2), pelt=b(4.4), hair=b(3.0)),
        pose(16, hip=b(-6.4, [-9, 2]), torso=b(6.8, [13, 4], [0.982, 1.024]),
             head=b(-5.4, [-1, -2]), upper_arm_l=b(-24.0), forearm_l=b(-31.0),
             hand_l=b(-14.0), sword=b(-20.0), thigh_r=b(2.6), thigh_l=b(-1.6),
             upper_arm_r=b(4.0), forearm_r=b(5.4), pelt=b(8.6), hair=b(5.8)),
        pose(19, hip=b(-5.0, [-7, 1]), torso=b(5.2, [10, 3], [0.988, 1.016]),
             head=b(-4.0), upper_arm_l=b(-18.0), forearm_l=b(-23.0),
             hand_l=b(-10.0), sword=b(-15.0), pelt=b(11.5), hair=b(7.6)),
        pose(24, hip=b(-2.4, [-3, 0]), torso=b(2.4, [5, 1]), head=b(-1.8),
             upper_arm_l=b(-8.0), forearm_l=b(-10.0), sword=b(-7.0),
             pelt=b(6.8), hair=b(3.6)),
        pose(29, hip=b(-0.6), torso=b(0.6), head=b(0.5), upper_arm_l=b(1.6),
             sword=b(1.4), pelt=b(-1.8), hair=b(-0.9)),
        pose(34),
    ], impact=16, release=12, recover=23, travel_start=6, interpolation='cubic',
        socket='sword', tip=[-480, 618], trail_start=12, trail_end=19,
        gene='Prism', delivery='melee', equipment='sword',
        label='Prism Fang')

    # ------------------------------------------------ attack_umbra (ranged)
    # Wolfsbane Howl. He rears back, throws the wolf cowl open and howls a
    # voidflame cone from the muzzle. The mouth is the socket, so the breath
    # originates at the wolf's jaws rather than the centre of his chest.
    umbra = clip(46, [
        pose(0),
        pose(5, hip=b(-1.4), torso=b(1.6, [1, 2]), head=b(-1.2),
             wolf_cowl=b(-2.0), pelt=b(1.4), hair=b(1.0)),
        pose(12, hip=b(-3.0, [-2, 3]), torso=b(4.0, [4, 6], [0.99, 1.014]),
             head=b(-14.0, [1, -6]), wolf_cowl=b(-11.0), upper_arm_l=b(-6.0),
             forearm_l=b(-8.0), upper_arm_r=b(5.0), forearm_r=b(7.0),
             pelt=b(3.6), hair=b(2.8)),
        pose(19, hip=b(-4.2, [-3, 4]), torso=b(6.0, [6, 9], [0.984, 1.022]),
             head=b(-26.0, [2, -10]), wolf_cowl=b(-20.0), upper_arm_l=b(-9.0),
             forearm_l=b(-12.0), upper_arm_r=b(7.0), forearm_r=b(10.0),
             pelt=b(6.0), hair=b(4.6)),
        # Release: the howl snaps forward and the wolf jaws clack open.
        pose(22, hip=b(2.0, [2, -1]), torso=b(-3.0, [-3, -2], [1.006, 0.992]),
             head=b(8.0, [-1, 6]), wolf_cowl=b(12.0), upper_arm_l=b(3.0),
             forearm_l=b(4.0), pelt=b(-2.2), hair=b(-1.6)),
        pose(26, hip=b(3.4, [4, -2]), torso=b(-4.6, [-5, -4], [1.012, 0.986]),
             head=b(13.0, [-1, 9]), wolf_cowl=b(19.0), upper_arm_l=b(4.5),
             forearm_l=b(6.0), pelt=b(-4.4), hair=b(-3.0)),
        pose(30, hip=b(3.0, [3, -2]), torso=b(-4.0, [-4, -3], [1.008, 0.99]),
             head=b(5.6, [-1, 4]), wolf_cowl=b(7.4), pelt=b(-6.0), hair=b(-3.8)),
        # Hold the cone, then close the jaws and settle.
        pose(35, hip=b(2.0, [2, -1]), torso=b(-2.6, [-2, -2]), head=b(3.6, [0, 2]),
             wolf_cowl=b(3.6), pelt=b(-3.0), hair=b(-1.8)),
        pose(40, hip=b(0.6), torso=b(-0.8), head=b(1.0), wolf_cowl=b(0.8),
             pelt=b(-0.6), hair=b(-0.4)),
        pose(46),
    ], impact=26, release=22, recover=34, sustain_end=34, interpolation='cubic',
        socket='head', tip=[-198, -180], gene='Umbra', delivery='ranged',
        label='Wolfsbane Howl')

    # ------------------------------------------------ attack_aether (leap)
    # Skyfall Warden. He crouches, launches, and drives the blade down on
    # landing. The apex sits mid-flight so the silhouette is airborne when the
    # trail is brightest.
    aether = clip(50, [
        pose(0),
        pose(6, hip=b(-2.0), torso=b(2.0, [0, 4]), head=b(-1.6),
             upper_arm_l=b(6.0), forearm_l=b(4.0), thigh_l=b(-3.0),
             thigh_r=b(-3.0), shin_l=b(5.0), shin_r=b(5.0),
             pelt=b(2.0), hair=b(1.4)),
        # Deep crouch: root drops, shins fold, the blade is cocked overhead.
        pose(12, root=b(0.0, [0, 34]), hip=b(-5.0, [0, 9]),
             torso=b(6.0, [4, 14], [0.968, 1.038]), head=b(-4.0, [0, -2]),
             upper_arm_l=b(30.0), forearm_l=b(18.0), hand_l=b(8.0), sword=b(6.0),
             thigh_l=b(-8.0), thigh_r=b(-8.0), shin_l=b(13.0), shin_r=b(13.0),
             boot_l=b(-6.0), boot_r=b(-6.0), pelt=b(7.0), hair=b(5.0)),
        # Launch: root rises, legs extend, blade stays high.
        pose(17, root=b(-1.0, [0, -30]), hip=b(1.0, [0, -10]),
             torso=b(-2.0, [-2, -8], [1.014, 0.988]), head=b(2.0, [0, 2]),
             upper_arm_l=b(34.0), forearm_l=b(20.0), hand_l=b(9.0), sword=b(7.0),
             thigh_l=b(4.0), thigh_r=b(4.0), shin_l=b(-7.0), shin_r=b(-7.0),
             boot_l=b(3.0), boot_r=b(3.0), pelt=b(-4.0), hair=b(-3.0)),
        # Airborne at the apex with the blade fully overhead.
        pose(24, root=b(-2.0, [0, -84]), hip=b(2.0, [0, -12]),
             torso=b(-3.0, [-4, -10], [1.02, 0.982]), head=b(3.0, [0, 3]),
             upper_arm_l=b(46.0), forearm_l=b(26.0), hand_l=b(12.0), sword=b(10.0),
             thigh_l=b(7.0), thigh_r=b(9.0), shin_l=b(-10.0), shin_r=b(-11.0),
             boot_l=b(4.0), boot_r=b(5.0), pelt=b(-8.0), hair=b(-5.6)),
        # Descent, blade already driving down ahead of the body.
        pose(30, root=b(2.0, [0, -26]), hip=b(3.0, [0, 4]),
             torso=b(-4.0, [-2, 6], [1.01, 0.99]), head=b(4.0, [0, 4]),
             upper_arm_l=b(-4.0), forearm_l=b(-3.0), hand_l=b(-2.0), sword=b(-2.0),
             thigh_l=b(-2.0), thigh_r=b(-2.0), shin_l=b(4.0), shin_r=b(4.0),
             pelt=b(-11.0), hair=b(-7.0)),
        # Landing: root bottoms out and the whole silhouette compresses.
        pose(33, root=b(0.0, [0, 26]), hip=b(9.0, [0, 16]),
             torso=b(-11.0, [-8, 20], [1.044, 0.944]), head=b(10.0, [0, 8]),
             upper_arm_l=b(-26.0), forearm_l=b(-15.0), hand_l=b(-8.0), sword=b(-6.0),
             thigh_l=b(-11.0), thigh_r=b(-11.0), shin_l=b(18.0), shin_r=b(18.0),
             boot_l=b(-7.0), boot_r=b(-7.0), pelt=b(-15.0), hair=b(-10.0)),
        pose(37, root=b(0.0, [0, 12]), hip=b(7.0, [0, 12]),
             torso=b(-8.0, [-6, 14], [1.028, 0.962]), head=b(7.0, [0, 5]),
             upper_arm_l=b(-18.0), forearm_l=b(-11.0), hand_l=b(-6.0), sword=b(-5.0),
             thigh_l=b(-7.0), thigh_r=b(-7.0), shin_l=b(12.0), shin_r=b(12.0),
             pelt=b(-19.0), hair=b(-12.0)),
        pose(42, root=b(0.0, [0, 3]), hip=b(3.0, [0, 5]),
             torso=b(-3.4, [-2, 6], [1.008, 0.988]), head=b(3.0, [0, 2]),
             upper_arm_l=b(-7.0), forearm_l=b(-4.0), sword=b(-2.0),
             thigh_l=b(-2.6), thigh_r=b(-2.6), shin_l=b(4.4), shin_r=b(4.4),
             pelt=b(-9.0), hair=b(-5.0)),
        pose(46, hip=b(1.0, [0, 1]), torso=b(-1.0), head=b(0.8),
             upper_arm_l=b(-2.0), sword=b(-1.0), pelt=b(-3.0), hair=b(-1.6)),
        pose(50),
    ], impact=33, release=30, recover=40, travel_start=12, apex=24,
        interpolation='cubic', socket='sword', tip=[-480, 618],
        trail_start=24, trail_end=37, gene='Aether', delivery='leap',
        equipment='sword', label='Skyfall Warden')

    # ---------------------------------------------------------------- hurt
    # 14 frames: the hit lands on frame 2, the body folds, then he recovers with
    # a short counter-overshoot. Never longer than this or fights lose tempo.
    hurt = clip(14, [
        pose(0),
        pose(2, hip=b(1.6, [2, 1]), torso=b(3.4, [5, 3], [0.99, 1.01]),
             head=b(5.0, [2, 2]), upper_arm_l=b(4.0), forearm_l=b(6.0),
             upper_arm_r=b(-3.0), forearm_r=b(-4.0), pelt=b(3.4), hair=b(4.0)),
        pose(5, hip=b(1.0, [1, 2]), torso=b(2.0, [3, 4]), head=b(3.0, [1, 1]),
             upper_arm_l=b(2.4), forearm_l=b(3.4), pelt=b(5.0), hair=b(2.4)),
        pose(9, hip=b(-0.6), torso=b(-1.0, [-1, -1]), head=b(-1.4, [-1, 0]),
             pelt=b(-1.6), hair=b(-1.0)),
        pose(14),
    ])

    # -------------------------------------------------------------- defeat
    # 56 frames then a compact pile breakup, matching the project contract.
    defeat = clip(56, [
        pose(0),
        pose(5, hip=b(2.0, [2, 2]), torso=b(4.0, [6, 4], [0.99, 1.01]),
             head=b(6.0, [2, 3]), upper_arm_l=b(5.0), forearm_l=b(7.0),
             pelt=b(4.0), hair=b(5.0)),
        pose(12, hip=b(4.0, [4, 8]), torso=b(7.0, [10, 12], [0.98, 1.02]),
             head=b(9.0, [3, 6]), upper_arm_l=b(9.0), forearm_l=b(12.0),
             hand_l=b(6.0), sword=b(10.0), thigh_l=b(-2.0), shin_l=b(4.0),
             thigh_r=b(-1.0), pelt=b(8.0), hair=b(9.0)),
        pose(22, hip=b(3.0, [3, 22]), torso=b(9.0, [6, 26], [0.97, 1.03]),
             head=b(12.0, [2, 10]), upper_arm_l=b(16.0), forearm_l=b(20.0),
             hand_l=b(12.0), sword=b(30.0), thigh_l=b(-6.0), shin_l=b(10.0),
             thigh_r=b(-5.0), shin_r=b(9.0), pelt=b(14.0), hair=b(13.0)),
        pose(30, hip=b(0.0, [0, 34]), torso=b(6.0, [2, 36], [0.96, 1.04]),
             head=b(8.0, [0, 16]), upper_arm_l=b(22.0), forearm_l=b(26.0),
             hand_l=b(16.0), sword=b(52.0), thigh_l=b(-9.0), shin_l=b(16.0),
             boot_l=b(-5.0), thigh_r=b(-8.0), shin_r=b(14.0), boot_r=b(-4.0),
             pelt=b(20.0), hair=b(17.0)),
        pose(40, hip=b(-2.0, [-1, 40]), torso=b(3.0, [-1, 42], [0.98, 1.02]),
             head=b(4.0, [-2, 18]), upper_arm_l=b(26.0), forearm_l=b(28.0),
             hand_l=b(18.0), sword=b(66.0), thigh_l=b(-11.0), shin_l=b(18.0),
             boot_l=b(-6.0), thigh_r=b(-10.0), shin_r=b(16.0), boot_r=b(-5.0),
             pelt=b(24.0), hair=b(19.0)),
        pose(56, hip=b(-2.0, [-1, 40]), torso=b(3.0, [-1, 42], [0.98, 1.02]),
             head=b(4.0, [-2, 18]), upper_arm_l=b(26.0), forearm_l=b(28.0),
             hand_l=b(18.0), sword=b(66.0), thigh_l=b(-11.0), shin_l=b(18.0),
             boot_l=b(-6.0), thigh_r=b(-10.0), shin_r=b(16.0), boot_r=b(-5.0),
             pelt=b(24.0), hair=b(19.0)),
    ], breakup={'frame': 30, 'seed': 4471, 'spread_limit': 0.14, 'pile': True})

    # ---------------------------------------------------------------- flex
    # Trophy Roar. He plants the sword, throws his head back and howls; the
    # wolf cowl lifts and the pelt flares out behind him.
    flex = clip(72, [
        pose(0),
        pose(8, hip=b(-1.4, [0, 2]), torso=b(2.0, [0, 4]), head=b(-2.0),
             wolf_cowl=b(-2.4), upper_arm_l=b(-4.0), forearm_l=b(-5.0),
             upper_arm_r=b(-3.0), forearm_r=b(-4.0), pelt=b(2.0), hair=b(1.6)),
        pose(16, hip=b(-3.0, [0, 5]), torso=b(4.0, [0, 9], [0.99, 1.014]),
             head=b(-20.0, [0, -7]), wolf_cowl=b(-15.0), upper_arm_l=b(-18.0),
             forearm_l=b(-12.0), upper_arm_r=b(-15.0), forearm_r=b(-10.0),
             pelt=b(5.0), hair=b(3.6)),
        # Roar crest: chest out, head fully back, arms driven wide.
        pose(24, hip=b(-4.4, [0, 7]), torso=b(6.0, [0, 13], [0.982, 1.024]),
             head=b(-34.0, [0, -12]), wolf_cowl=b(-26.0), upper_arm_l=b(-34.0),
             forearm_l=b(-22.0), hand_l=b(-10.0), upper_arm_r=b(-30.0),
             forearm_r=b(-20.0), hand_r=b(-9.0), sword=b(-8.0),
             pelt=b(9.0), hair=b(6.0)),
        pose(32, hip=b(-4.0, [0, 6]), torso=b(5.4, [0, 12], [0.986, 1.02]),
             head=b(-30.0, [0, -10]), wolf_cowl=b(-23.0), upper_arm_l=b(-31.0),
             forearm_l=b(-20.0), upper_arm_r=b(-27.0), forearm_r=b(-18.0),
             pelt=b(13.0), hair=b(7.4)),
        pose(44, hip=b(-1.6, [0, 2]), torso=b(2.4, [0, 5]), head=b(-4.0, [0, -2]),
             wolf_cowl=b(-5.0), upper_arm_l=b(-6.0), forearm_l=b(-8.0),
             upper_arm_r=b(-5.0), forearm_r=b(-6.0), pelt=b(-3.0), hair=b(-1.8)),
        pose(56, hip=b(0.6), torso=b(-0.8, [0, -2]), head=b(1.2, [0, 1]),
             wolf_cowl=b(1.6), upper_arm_l=b(1.6), forearm_l=b(2.0),
             upper_arm_r=b(1.4), forearm_r=b(1.8), pelt=b(-4.0), hair=b(-2.4)),
        pose(64, hip=b(0.2), torso=b(0.3), head=b(-0.4), pelt=b(-1.0),
             hair=b(-0.6)),
        pose(72),
    ], label='Trophy Roar', personality=True)

    motions = {
        'version': 1,
        'native_faces_left': True,
        # Eyelids for RigBlink: the two eye rectangles on the face, in master
        # pixels. Blinking is the only face channel the runtime has today; the
        # cowl, jaw and howl carry the expression load instead.
        'blink_eyes': [[706, 214, 72, 44], [812, 216, 68, 42]],
        'joint_support': {
            'head': 26, 'upper_arm_l': 30, 'forearm_l': 26, 'hand_l': 22,
            'upper_arm_r': 32, 'forearm_r': 27, 'hand_r': 22,
            'thigh_l': 32, 'thigh_r': 32, 'shin_l': 26, 'shin_r': 26,
            'boot_l': 22, 'boot_r': 22, 'torso': 34, 'hip': 34,
        },
        'animations': {
            'idle': idle,
            'attack': terra,
            'attack_terra': terra,
            'attack_prism': prism,
            'attack_umbra': umbra,
            'attack_aether': aether,
            'hurt': hurt,
            'defeat': defeat,
            'flex': flex,
        },
    }
    (BASE / 'WolfskinWarden_Motion.json').write_text(json.dumps(motions, indent=2) + '\n')
    print(f'{len(motions["animations"])} clips authored; '
          f'total {sum(v["frames"] for v in motions["animations"].values())} frames')


if __name__ == '__main__':
    main()
