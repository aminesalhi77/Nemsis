# Aqua — Orb Toss (personality)

## Intent and reference
Aqua playfully lifts its water orb, watches it bob, then guides it back above
the hand. This is a random personality action, not an attack. The MGG animation
skill was reread. Inspected viewer source shows nested poses and independently
timed effects, but comparable Aqua personality playback was not observed.
Motion and procedural effects are original. No MGG or MyCreativeFX assets were
used; MyCreativeFX game redistribution terms remain unverified.

## Motion and rig
The dedicated `Animations/flex.json` is 96 frames at 24 fps, non-looping and
retains `personality: true`. Frames 0–24 prepare, 24–60 lift and drift the orb,
and 60–96 settle. Root, torso and legs remain fixed locally; head, arm, gills
and tail follow. The orb deliberately translates up to 96 master pixels while
remaining parented to arm_l; it is floating, not a physically attached hand.
Idle, attacks, hurt and the shared ash timeline are unchanged.

The prior local alpha audit found no direct parent-child overlap within 30
pixels of head, gill and arm pivots. Pivots may lie away from seams and seam
overlays were not measured; this neither proves gaps nor continuity. No artwork
or rig repair was made. Review both facings, gills, neck, arms, waist and tail
base on PC; repair if needed. Verify the orb returns to its idle position and
that its path, eye line and hand gesture read at battle scale.

## Effects and shared defeat correction
Existing Aqua bubbles remain. A flex-only ring of droplets is attached to the
orb sprite's joint and follows its sampled transform; the visual center and
radius around its artwork need PC verification. Effects are cosmetic. The old
AquaAmbient defeat pool was removed because it conflicted with the inherited
shared ash-only defeat; ambient bubbles are suppressed during defeat. This does
not prove every Aqua shader or defeat transition renders correctly.

Static checks cover split registration, preserved clips, orb hierarchy,
state-scoped effect, removal of the pool and shared ash timeline. They do not
prove runtime or visual quality. No Godot, headless engine or screenshots were
run. Review both facings, joints, orb and droplets, auto-flex, return to idle,
shared defeat and revival on PC.
