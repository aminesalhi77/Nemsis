# Mecha — Reactor Patrol (idle)

## Identity and reference
Mecha is a mechanical canine with a cyan chest reactor and exposed gears. It
scans slowly while arms settle and the head and shoulder gears counter-rotate.
The MGG animation skill was reread. Inspected viewer source illustrates nested
poses and independent timed effects, but comparable Mecha idle playback was
not observed. Motion and procedural effects are original. No MGG or
MyCreativeFX assets were used; MyCreativeFX redistribution terms remain
unverified.

## Motion and rig
The dedicated `Animations/idle.json` loops over 144 frames at 24 fps (six
seconds), with matching endpoints. Head, arms and gears move in offset phases;
root, torso, shoulder and legs remain fixed locally. The gears oscillate, not
continuously spin. Head gear follows head, shoulder gear follows shoulder,
and fists follow arms. Existing reactor glow and sparks remain. Personality,
attacks, hurt, inline fallback and shared ash timeline remain unchanged.

A local rest-pose alpha audit within 30 pixels of configured pivots found zero
direct parent-child overlap at head, shoulder, arms, fists and gears. Pivots
may be away from seams and seam overlays were not measured; this neither
proves gaps nor continuity. No artwork or rig repair was made. Rest alpha
reconstruction is not a motion check. Review both facings, neck, gear mounts,
shoulders, elbows, wrists, hips and feet on PC; repair if needed. Small
movements may not read clearly at battle scale.

## Effects and verification
An idle-only cyan diagnostic ring and pulses use the sampled six-second idle
clock behind the figure. The floor anchor is an estimated actor origin, not
verified foot contact. Auto-flex may interrupt the loop. Existing reactor code
can emit sparks during defeat; compatibility with the shared ash-only rule
needs separate review and was not changed here.

Static checks cover registration, loop endpoints, hierarchy, state scope,
preserved clips and shared ash timeline, not runtime or visual quality. No
Godot, headless engine or screenshots were run. Review both facings, joints,
gear extremes, loop, floor, auto-flex, shared defeat and revival on PC.
