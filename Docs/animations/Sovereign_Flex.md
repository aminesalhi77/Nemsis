# Crystalline Sovereign: The Sovereign’s Challenge

## Intent and reference
This is a non-damaging personality action for the existing armored dragon,
not an attack or a new mutant. A planted guard draws up, lifts its weapon in
challenge, holds a regal stare, then lowers back into idle. The previous variant
list randomly selected older taunts instead of the newly authored flex; this
clip deliberately selects itself only. The two prior taunt clips remain intact
and can still be selected explicitly.

The MGG Animator research skill was reread: its examined viewer source shows
nested interpolation and separate effects, not proof of any specific performance.
No comparable MGG dragon animation was watched; poses, VFX and timing here are
original, with no copied assets. MyCreativeFX redistribution terms remain
unverified, so no third-party assets are used.

## Rig and choreography
The 21-part rig has torso and hip under root, the sword under left hand, and the
tail tip under tail base. Root/hip/leg/boot tracks and the sword's own track are
not animated: the sword follows the arm hierarchy. The 72-frame 24-fps sequence
uses frames 0–8 for anticipation, 8–27 for the arm lift, 27–43 for the held
challenge and 43–72 for recovery. Tail base and tip peak at different times.
A timed crown of seven translucent crystal spikes appears behind the head and
shoulders, accompanied by three wide broken elliptical arena rings. Effect
strength rises with the salute and fades before idle; seeking or interruption
uses the same animation clock, and other states immediately hide it. The effect
has no damage or combat timing and is not an attack VFX.

Existing static overlap auditing warned about left shoulder, sword and both tail
joints. Smaller tail rotations and an unanimated sword are precautions, not a
repair or proof of continuous silhouettes. Torso/shoulder/arm rotations are
still substantial enough to require scrutiny in motion. On PC review both
facings, weapon grip, shoulder/neck, tail seams, VFX positioning and occlusion,
flex selection and recovery, and interruption by hurt/defeat/revival. If seams
open, fix the rig/art rather than relying on joint positions alone.

## Verification
Static tests check the separate resource, timing, planted tracks, selection,
state-gated effect and non-flex clips against the prior branch commit. They do
not run Godot, validate runtime types, render a frame, or prove the gesture reads
well. The user will review playback on PC.
