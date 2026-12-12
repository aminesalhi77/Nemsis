# Abyssal Diver — Bubble Inspection (personality)

## Intent and reference
The pressure-suited diver notices a bubble in its helmet, tilts and makes a
curious large-claw gesture before settling. This is a random personality action,
not an attack. The MGG animation skill was reread; the inspected viewer source
illustrates nested poses and timed effects, but comparable diver personality
playback was not observed. Motion and procedural effects are original. No MGG
or MyCreativeFX assets were used; MyCreativeFX game redistribution terms
remain unverified.

## Motion and rig
The dedicated `Animations/flex.json` is 120 frames at 24 fps, non-looping, and
retains `personality: true`. Frames 0–30 prepare, 30–75 hold and subtly counter,
and 75–120 settle. Root, torso, legs and shoulders stay at rest locally; the
large claw follows `arm_r` without independent translation or rotation. The
existing auto-flex selection is unchanged. Idle, attacks, hurt, legacy fallback
and inherited shared ash defeat are unchanged.

The suit is cut into pieces with existing seam overlays. The prior rest-pose
alpha audit found no direct parent-child overlap within 30 pixels of head,
shoulder, arm and claw pivots. Pivots may be away from seams and overlays were
not measured, so this neither proves a gap nor continuity. No art or rig repair
was made. Check helmet, neck, shoulders, elbows, claws and hips in both facings
on PC; repair as necessary. Small rotations may not read clearly at combat size.

## Effects and limitations
Existing helmet glow and flex bubble remain; the bubble is independently
animated in master coordinates, not tracked to the head, and eye contact is
not verified. A flex-only pressure halo and bubbles are drawn behind the suit,
sampled from the animation clock. Its center is an estimate and may be
occluded. Effects are cosmetic. Static tests cover registration, state scope,
timings, hierarchy, preserved clips and shared defeat, not runtime or visual
quality. No Godot, headless engine or screenshots were run. Review both facings,
bubble and halo placement, gesture, joints, auto-flex, return to idle, shared
ash defeat and revival on PC.
