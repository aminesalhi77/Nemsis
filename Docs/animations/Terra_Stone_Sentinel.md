# Terra — Stone Sentinel (idle)

## Identity and reference
Terra is a broad, stone-armored creature with heavy fists and green crystal
shoulders. It holds its ground, scanning slowly while arms and tail follow.
The MGG animation skill was reread. Inspected viewer source shows nested poses
and independently timed effects, but comparable Terra idle playback was not
observed. Motion and procedural effects are original. No MGG or MyCreativeFX
assets were used; MyCreativeFX redistribution terms remain unverified.

## Motion and rig
The dedicated `Animations/idle.json` loops over 168 frames at 24 fps (seven
seconds), with matching endpoints. Head, arms and tail move in staggered
phases; root, torso, shoulders and legs remain fixed locally. Fists follow
arms, arms follow shoulders, and head follows torso. Existing ambient dust
remains. Personality, attacks, hurt, inline fallback and shared ash timeline
are unchanged.

A local rest-pose alpha audit within 30 pixels of configured pivots found zero
direct parent-child overlap at head, shoulders, arms and fists. Pivots may be
away from seams and seam overlays were not measured; this neither proves gaps
nor continuity. No artwork or rig repair was made; small rotations cannot
repair art. The rest alpha reconstruction is not a motion check. Review both
facings, neck, shoulders, elbows, wrists, hips, tail and feet on PC; repair if
needed. Small movements may not read clearly at battle scale.

## Effects and verification
Idle-only low stone rings and settling motes use the sampled seven-second idle
clock behind the figure. Their floor anchor is an estimated actor origin, not
verified foot contact. Auto-flex may interrupt the loop. Existing Terra ambient
can emit dust during defeat; compatibility with the shared ash-only rule needs
separate review and was not changed here.

Static checks cover registration, loop endpoints, hierarchy, state scope,
preserved clips and shared ash timeline, not runtime or visual quality. No
Godot, headless engine or screenshots were run. On PC review both facings,
joint extremes, loop, floor, auto-flex, shared defeat and revival.
