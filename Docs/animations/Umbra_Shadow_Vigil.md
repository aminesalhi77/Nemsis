# Umbra — Shadow Vigil (idle)

## Identity and reference
Umbra is a broad shadow creature with massive hands, a violet core and a
ragged cape. It holds a heavy stance, scanning slowly as arms, cape and tail
settle in offset phases. The MGG animation skill was reread. Inspected viewer
source illustrates nested poses and independently timed effects, but
comparable Umbra idle playback was not observed. Motion and procedural effects
are original. No MGG or MyCreativeFX assets were used; MyCreativeFX game
redistribution terms remain unverified.

## Motion and rig
The dedicated `Animations/idle.json` loops over 168 frames at 24 fps (seven
seconds), with matching endpoints. Head, arms, cape and tail move in offset
phases; root, torso, shoulders and legs remain fixed locally. Fists follow arms,
arms follow shoulders, cape follows torso and tail attaches to root. Existing
shadow wisps and shader remain. Personality, attacks, hurt, inline fallback
and shared ash timeline remain unchanged.

A local rest-pose alpha audit within 30 pixels of configured pivots found zero
direct parent-child overlap at head, shoulders, arms, fists and cape. Pivots
may be away from seams and seam overlays were not measured; this neither proves
gaps nor continuity. No artwork or rig repair was made. Rest alpha
reconstruction is not a motion check. Review both facings, neck, shoulders,
elbows, wrists, cape, hips, tail and feet on PC; repair if needed. Small
movements may not read clearly at battle scale.

## Effects and verification
An idle-only violet floor halo and motes use the sampled seven-second idle
clock behind the figure. The floor anchor is an estimated actor origin, not
verified foot contact. Auto-flex may interrupt the loop. Existing Umbra wisps
add defeat-specific effects; compatibility with the shared ash-only rule needs
separate review and was not changed here.

Static checks cover registration, loop endpoints, hierarchy, state scope,
preserved clips and shared ash timeline, not runtime or visual quality. No
Godot, headless engine or screenshots were run. Review both facings, joints,
loop, floor, auto-flex, shared defeat and revival on PC.
