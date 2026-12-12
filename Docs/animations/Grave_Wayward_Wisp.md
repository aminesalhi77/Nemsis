# Gravebound — Wayward Wisp (personality)

## Intent and reference
Gravebound notices the existing mischievous spirit circling its gravestone and
reaches curiously toward it, then settles. This is a random personality action,
not an attack. The MGG animation skill was reread. The inspected viewer source
illustrates nested poses and timed effects, but comparable Gravebound personality
playback was not observed. Motion and procedural effects are original. No MGG
or MyCreativeFX assets were used; MyCreativeFX redistribution terms remain
unverified.

## Motion and rig
The dedicated `Animations/flex.json` is 120 frames at 24 fps, non-looping,
and retains `personality: true`. Frames 0–30 notice and prepare, 30–75 hold
and counter, and 75–120 settle. Root, torso, legs and shoulders remain at rest
locally. The gravestone stays attached to its shoulder without independent
rotation; the claw follows its parent arm. Head and tail follow. Auto-flex
selection is unchanged. Idle, attacks, hurt, inline legacy fallback and shared
inherited ash defeat remain unchanged.

The previous local alpha audit found no direct parent-child overlap within 30
pixels of head, shoulder, gravestone, arm and claw pivots. Pivots may lie away
from seams and overlays were not measured; this neither proves gaps nor
continuity. No artwork or rig repair was made. Check both facings, neck, slab,
shoulders, elbow, claw, hips and tail base on PC; repair as needed. Small
rotations may not read clearly at combat size.

## Effects and limitations
The existing foreground spirit and grave wisps remain. The spirit follows its
existing master-coordinate path; its eye alignment and contact with the moving
claw are not verified. A flex-only broken violet halo appears behind the body
and fades before the action ends. Its position is estimated from master size
and may be occluded. Effects are cosmetic and deal no damage.

Static checks cover separation, timings, hierarchy, scope, preserved clips and
shared defeat, not engine behavior or visual quality. No Godot, headless engine
or screenshots were run. On PC review both facings, gesture readability, spirit
path, halo, seams, auto-flex, return to idle, shared defeat and revival.
