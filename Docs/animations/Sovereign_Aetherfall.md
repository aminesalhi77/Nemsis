# Crystalline Sovereign — Aetherfall Execution

## Identity and reference
Aetherfall is the existing armored dragon's Aether sword leap, not a new mutant
or the separate Chinese-style Ember Serpent. MGG Animator's inspected source
informed the separation of nested pose keys, movement scheduling and independent
effects, but no comparable dragon leap was observed in playback. This is an
original animation and procedural VFX, not a reproduction of an MGG move. No
third-party assets were used; MyCreativeFX redistribution terms remain
unverified.

## Rig, sequence and combat
`Animations/attack_aether.json` is a 72-frame 24-fps clip. Frames 0–10 brace;
the director launches at frame 10 and reaches the leap apex at 27; the sword
sweeps down to release and contact at 38; the director begins returning home at
47 and the clip ends at 72. The AttackDirector's existing single contact signal
controls damage; VFX cause none. MoveChoreography moves the entire actor on an
arc toward the target using its contact-frame sword socket and returns the slot
home. Existing combat presentation controls the camera and HUD.

Torso and head lead, while the sword follows shoulder → upper arm → forearm →
hand; no independent sword track was added. Root, hip, leg and boot tracks remain
at rest locally, so the whole-body jump comes only from MoveChoreography. This
avoids leg pose seams but may appear stiff, requiring review. Tail rotations are
bounded. A prior static overlap audit flagged left shoulder, sword grip and tail
pivots. Restrained channels are not a rig repair or proof of continuity: inspect
neck, shoulder, arm, hand, sword and tail throughout the swing in both facings.
The leap target is the defender's ground contact point and the director offsets
by the weapon socket. The actual resulting footing, strike position and camera
framing have not been visually verified.

## Effects and checks
The identity- and move-scoped procedural effect builds a pale-gold broken
launch seal and sword charge, blue-white rising streaks, blade glints, and a
large landing ring with sixteen radiant crystal particles. Existing blade sweep,
aerial traces and landing effects remain as supporting layers. The landing
burst is gated at the shared contact time; all effects use the same sampled
clock, are non-gameplay and disappear with the director on cancellation/end.

Static tests check timing, contact and selection, split resource loading, planted
local tracks, intact sword hierarchy, bounded tail, unchanged other clips and
VFX guards. No Godot, headless runtime or screenshots were used. PC review must
check real playback, impact placement and timing, camera/HUD, recovery and
interruption, VFX brightness, both facings and joint continuity. Numeric tests
cannot establish visual quality or a complete animation approval.
