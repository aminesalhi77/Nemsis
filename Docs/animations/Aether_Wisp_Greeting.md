# Aether — Wisp Greeting (personality)

## Intent and reference
Aether notices a wandering light, gestures toward it and watches it drift
away. This is a random personality action, not an attack. The MGG animation
skill was reread. Inspected viewer source illustrates nested poses and timed
effects, but comparable Aether personality playback was not observed. Motion
and procedural effects are original. No MGG or MyCreativeFX assets were used;
MyCreativeFX game redistribution terms remain unverified.

## Motion and rig
The dedicated `Animations/flex.json` is 120 frames at 24 fps, non-looping and
retains `personality: true`. Frames 0–30 notice, 30–75 greet, and 75–120
settle. Root, torso and legs remain fixed locally; head, hair, scarf, arms and
tail move modestly. Hair follows head, scarf and arms follow torso, and tail
attaches to root. Idle, attacks, hurt, inline fallback and shared ash timeline
remain unchanged.

The prior local alpha audit found no direct parent-child overlap within 30
pixels of head, hair, scarf and arm pivots. Pivots may lie away from seams and
seam overlays were not measured; this neither proves gaps nor continuity. No
artwork or rig repair was made. Review both facings, hair, neck, scarf, arms,
hips and tail on PC; small rotations cannot repair artwork.

## Effects and shared defeat correction
The existing wisp follows an independent master-coordinate path, not the hand;
contact and eye alignment are not verified. A flex-only celestial halo appears
behind Aether; its estimated center may be obscured. Effects are cosmetic.
AetherWisps now returns without drawing during defeat, suppressing legacy
motes and rings that conflicted with shared ash-only defeat. The common ash
timeline is unchanged; shader fade and revival remain unverified.

Static checks cover split registration, timing, hierarchy, state scope,
preserved clips, defeat suppression and shared ash timeline, not runtime or
visual quality. No Godot, headless engine or screenshots were run. On PC review
both facings, joints, wisp path, halo, auto-flex, return to idle, shared defeat
and revival.
