# Aether — Celestial Vigil (idle)

## Identity and reference
Aether is a luminous, long-haired creature with a flowing scarf and tail. It
holds a poised stance while its head leads a slow look and the flowing parts
follow. The MGG animation skill was reread. Inspected viewer source shows
nested poses and independently timed effects, but comparable Aether idle
playback was not observed. Motion and procedural effects are original. No MGG
or MyCreativeFX assets were used; MyCreativeFX redistribution terms remain
unverified.

## Motion and rig
The dedicated `Animations/idle.json` loops over 144 frames at 24 fps (six
seconds), with matching endpoints. Head, hair, scarf, arms and tail move in
offset phases; root, torso and legs remain fixed locally. Hair follows head,
scarf and arms follow torso, and tail attaches to root. Existing celestial
wisps and glow remain. Personality, attacks, hurt, inline fallback and shared
ash timeline remain unchanged.

A local rest-pose alpha audit within 30 pixels of configured pivots found zero
direct parent-child overlap at head, hair, scarf and arms. Pivots may be away
from seams and overlays were not measured; this neither proves gaps nor
continuity. No artwork or rig repair was made. Rest alpha reconstruction is
not a motion check. Review both facings, hair, neck, scarf, arms, hips, tail and
feet on PC; repair if needed. Small movements may not read at battle scale.

## Effects and verification
An idle-only pale-blue floor halo and drifting motes use the sampled six-second
idle clock behind the figure. The floor anchor is an estimated actor origin,
not verified foot contact. Auto-flex may interrupt the loop. Existing Aether
wisps add defeat-specific motes and rings; compatibility with the shared
ash-only rule needs separate review and was not changed here.

Static checks cover registration, loop endpoints, hierarchy, state scope,
preserved clips and shared ash timeline, not runtime or visual quality. No
Godot, headless engine or screenshots were run. Review both facings, joints,
loop, floor, auto-flex, shared defeat and revival on PC.
