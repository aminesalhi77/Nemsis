# Terra — Pebble Inspection (personality)

## Intent and reference
Terra notices a small stone, turns its heavy fist as though inspecting it,
then settles. This is a random personality action, not an attack. The MGG
animation skill was reread. Inspected viewer source illustrates nested poses
and timed effects, but comparable Terra personality playback was not observed.
Motion and procedural effects are original. No MGG or MyCreativeFX assets were
used; MyCreativeFX game redistribution terms remain unverified.

## Motion and rig
The dedicated `Animations/flex.json` is 96 frames at 24 fps, non-looping and
retains `personality: true`. Frames 0–24 notice, 24–60 inspect, and 60–96
settle. Root, torso, shoulders and legs remain fixed locally; head, arm, fist
and tail move modestly. Fist follows arm, which follows shoulder. Idle,
attacks, hurt, inline fallback and shared ash timeline remain unchanged.

The prior local alpha audit found no direct parent-child overlap within 30
pixels of head, shoulder, arm and fist pivots. Pivots may lie away from seams
and seam overlays were not measured; this neither proves gaps nor continuity.
No artwork or rig repair was made. Review both facings, neck, shoulders,
elbows, wrists, waist and tail on PC; small rotations cannot repair artwork.

## Effects and shared defeat correction
The existing pebble is attached to the fist sprite and follows an independent
local toss path. Its contact with the hand and eye line are not verified. A
flex-only warm stone halo appears behind Terra; its estimated center may be
obscured. Effects are cosmetic. The old TerraAmbient defeat dust was removed
because it conflicted with shared ash-only defeat. The common ash timeline is
unchanged; runtime defeat and revival remain unverified.

Static checks cover split registration, timing, hierarchy, state scope,
preserved clips, removal of defeat dust and shared ash timeline. They cannot
prove runtime or visual quality. No Godot, headless engine or screenshots were
run. On PC review both facings, seams, pebble alignment, halo, auto-flex,
return to idle, shared defeat and revival.
