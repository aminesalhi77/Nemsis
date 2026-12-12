# Pyro — Ember Watch (idle)

## Identity and reference
Pyro is a small fire-bearing reptile with a flaming crest, curled tail and
floating hand-flame, distinct from Ember Serpent. It scans slowly while arms
and tail follow. The MGG animation skill was reread. Inspected viewer source
shows nested poses and independently timed effects, but comparable Pyro idle
playback was not observed. Motion and procedural effects are original. No MGG
or MyCreativeFX assets were used; MyCreativeFX game redistribution terms remain
unverified.

## Motion and rig
The dedicated `Animations/idle.json` loops over 144 frames at 24 fps (six
seconds), with matching endpoints. Head, arms and tail move in offset phases;
root, torso and legs remain fixed locally. The floating orb follows arm_r with
no independent idle translation. Jaw remains neutral for this idle; it is not
visually verified. Existing flame shader and embers remain. Personality,
attacks, hurt, inline fallback and shared ash timeline remain unchanged.

A local rest-pose alpha audit within 30 pixels of configured pivots found zero
direct parent-child overlap at head, arms, orb and jaw. Pivots may be away from
seams and seam overlays were not measured; this neither proves gaps nor
continuity. The orb is intentionally separate from the hand. No artwork or rig
repair was made. Rest alpha reconstruction is not a motion check. Review both
facings, neck, arms, jaw, orb, hips, tail and feet on PC; repair if needed.
Small movements may not read clearly at battle scale.

## Effects and verification
An idle-only ember ring and rising sparks use the sampled six-second idle clock
behind the figure. The floor anchor is an estimated actor origin, not verified
foot contact. Auto-flex may interrupt the loop. Existing flame cooling and
embers during defeat need separate review against the shared ash-only rule.

Static checks cover registration, loop endpoints, hierarchy, state scope,
preserved clips and shared ash timeline, not runtime or visual quality. No
Godot, headless engine or screenshots were run. Review both facings, joints,
loop, floor, auto-flex, shared defeat and revival on PC.
