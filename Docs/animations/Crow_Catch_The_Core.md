# Crow Reactor — Catch the Core personality flex

## Identity and reference
Crow Reactor is the existing crow-headed mechanic with a green reactor pack.
This random personality action has him try to catch an escaping capsule, inspect
it and let reactor suction return it. It is not a damage-dealing attack. The MGG
Animator skill was reread: inspected source illustrates nested poses, separately
timed effects and transport, but no comparable crow performance was watched.
The choreography and procedural effects are original; no third-party assets were
used and MyCreativeFX redistribution terms remain unverified.

## Timing, rig and variants
The separate `Animations/flex.json` is 192 frames at 24 fps. At approximately
frame 13 the capsule leaves the pack; frame 41 is the first miss, frame 67 the
rebound, frame 88 the catch; the capsule remains near the right claw until frame
116, then returns to the pack by frame 155. Frames 155–192 settle. The head,
torso, pack, arms/forearms and claws move on staggered keys around those beats.
Root and leg tracks stay at rest. The existing `flex_spark` variant, its timings
and the variant selection list are unchanged: they remain alternating random
personality choices and have the same eight-second duration.

The visible mutant remains one continuously UV-warped source image. The capsule
is independently drawn and its pack/claw anchors use the existing inverse
surface mapper on every sample. Arm and claw keys affect localized deformation,
not actual articulated reaching; a plausible catch, contact with the capsule,
leg grounding and connected silhouette are **not guaranteed**. The previously
accepted-as-better surface was not fully visually approved. Inspect both facings
and every miss, catch and return on PC; correct the rig/effect if it looks like
floating hands, penetration or a missed catch.

## Effects and verification
The existing capsule trail, catch sparks, suction stream and return pulse remain;
a new green pressure ring and sparks occur at capsule release. The new accent
runs only in the capsule draw branch: the spark variant returns before it.
All prop positions/effects sample the same animation time and have no gameplay
or damage. Existing shared ash defeat remains unchanged.

Static tests check separate clip registration, selection and variant preservation,
pose timing, scoped effects, sampled warp folding and mapper round-trip. Those
checks cannot establish rendered quality, hand contact, export, interruption or
visual continuity. No Godot, headless engine or screenshots were run. PC review
should include interruptions by attacks/hurt/defeat, revival, both facings,
prop layering, timing, silhouette and whether the acting reads at battle scale.
