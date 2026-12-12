# Umbra — Shadow Companion (personality)

## Intent and reference
Umbra notices a small shadow creature, offers a hand and watches it approach
before settling. This is a random personality action, not an attack. The MGG
animation skill was reread. Inspected viewer source illustrates nested poses
and timed effects, but comparable Umbra personality playback was not observed.
Motion and procedural effects are original. No MGG or MyCreativeFX assets were
used; MyCreativeFX game redistribution terms remain unverified.

## Motion and rig
The dedicated `Animations/flex.json` is 120 frames at 24 fps, non-looping and
retains `personality: true`. Frames 0–30 notice, 30–75 greet, and 75–120
settle. Root, torso, shoulders and legs remain fixed locally; head, arm, fist,
cape and tail move modestly. Fist follows arm, cape follows torso and tail
attaches to root. Idle, attacks, hurt, inline fallback and shared ash timeline
remain unchanged.

The prior local alpha audit found no direct parent-child overlap within 30
pixels of head, shoulder, arm, fist and cape pivots. Pivots may lie away from
seams and overlays were not measured; this neither proves gaps nor continuity.
No artwork or rig repair was made. Review both facings, neck, shoulders,
elbows, wrists, cape, hips and tail on PC; small rotations cannot repair art.

## Effects and shared defeat correction
The existing companion follows an independent master-coordinate path, not the
hand; contact and eye alignment are not verified. A flex-only violet halo
appears behind Umbra; its estimated center may be obscured. Effects are
cosmetic. UmbraWisps now returns without drawing during defeat, suppressing
legacy wisps and pool that conflicted with shared ash-only defeat. The common
ash timeline is unchanged; shader fade and revival remain unverified.

Static checks cover split registration, timing, hierarchy, state scope,
preserved clips, defeat suppression and shared ash timeline, not runtime or
visual quality. No Godot, headless engine or screenshots were run. On PC review
both facings, joints, wisp path, halo, auto-flex, return to idle, shared defeat
and revival.
