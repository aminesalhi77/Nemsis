# Aqua — Tidekeeper (idle)

## Identity and reference
Aqua is an axolotl-like water bearer with feathery gills, a curled tail and a
floating orb. Its head leads a slow look while gills follow and tail counters.
The MGG animation skill was reread. Inspected viewer source shows nested poses
and independent timed effects, but comparable Aqua playback was not observed;
this is an original design, not a reproduction. No MGG or MyCreativeFX assets
were used; MyCreativeFX game redistribution terms remain unverified.

## Motion and rig
The dedicated `Animations/idle.json` loops over 144 frames at 24 fps (six
seconds), with matching endpoints. Head, gills, arms and tail move in staggered
phases; root, torso and legs remain fixed locally. The orb remains a child of
arm_l with no independent idle translation; it is visually floating, not a
physical hand attachment. Gills attach to head, head and arms to torso, and
legs and tail to root. Existing water shader and ambient bubbles remain.
Personality, attacks, hurt and inherited shared ash timeline are unchanged.
Existing AquaAmbient also contains a defeat pool; this task does not remove or
verify that pre-existing effect against the shared-defeat presentation.

A local rest-pose alpha audit within 30 pixels of configured pivots found zero
direct parent-child overlap at head, gills, arms and orb. Pivots may be away
from seams and seam overlays were not measured; this neither proves gaps nor
continuity. The orb is intentionally separate from the hand. No art or rig
repair was made, and small rotations cannot repair artwork. Check both
facings, neck, gill roots, arms, hips, tail and orb placement on PC; repair if
needed. The static reconstructed alpha check covers rest silhouette only.

## Effects and verification
Idle-only cyan ripples and bubbles use the sampled six-second idle clock behind
the figure. The floor uses an estimated actor origin, not verified foot contact;
existing ambient bubbles use independent estimated master coordinates, not
gill or orb tracking. Auto-flex may interrupt the loop.

Static checks cover registration, loop endpoints, parent chains, scoped effects,
preserved clips and shared ash timeline, not runtime or visual quality. No
Godot, headless engine or screenshots were run. On PC review both facings,
joint extremes, battle-scale readability, orb, floor, auto-flex, shared defeat
(including the legacy pool) and revival.
