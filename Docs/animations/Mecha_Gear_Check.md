# Mecha — Gear Check (personality)

## Intent and reference
Mecha raises its claw slightly, studies a maintenance gear and makes a measured
adjustment before settling. This is a random personality action, not an attack.
The MGG animation skill was reread. Inspected viewer source illustrates nested
poses and timed effects, but comparable Mecha personality playback was not
observed. Motion and procedural effects are original. No MGG or MyCreativeFX
assets were used; MyCreativeFX game redistribution terms remain unverified.

## Motion and rig
The dedicated `Animations/flex.json` is 120 frames at 24 fps, non-looping and
retains `personality: true`. Frames 0–30 notice, 30–75 inspect, and 75–120
settle. Root, torso, shoulder and legs remain fixed locally; head, arm, fist
and mounted gears move. Fist follows arm, head gear follows head and shoulder
gear follows shoulder. Idle, attacks, hurt, inline legacy fallback and shared
ash timeline remain unchanged.

The prior local alpha audit found no direct parent-child overlap within 30
pixels of head, shoulder, arm, fist and gear pivots. Pivots may lie away from
seams and overlays were not measured; this neither proves gaps nor continuity.
No artwork or rig repair was made. Review both facings, neck, shoulder, wrists,
gear mounts and hips on PC; small rotations cannot repair artwork.

## Effects and shared defeat correction
The existing maintenance gear follows an independent path attached to the fist
sprite; its claw contact and eye line are not verified. A flex-only cyan halo
appears behind Mecha; its estimated center may be obscured. Effects are cosmetic.
MechaSystems now returns without drawing during defeat, suppressing legacy
reactor glow/sparks that could conflict with the shared ash-only presentation.
The common ash timeline is unchanged; shader and revival remain unverified.

Static checks cover split registration, timing, hierarchy, state scope,
preserved clips, defeat suppression and shared ash timeline, not runtime or
visual quality. No Godot, headless engine or screenshots were run. On PC review
both facings, joints, gear/claw alignment, halo, auto-flex, return to idle,
shared defeat and revival.
