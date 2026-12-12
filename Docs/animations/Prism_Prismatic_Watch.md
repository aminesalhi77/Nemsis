# Prism — Prismatic Watch (idle)

## Intent and reference
The small rainbow-crystal creature watches the arena with an alert head tilt,
staggered arms and a counter-sweeping tail. It is distinct from Crystalline
Sovereign. The MGG animation skill was reread. Inspected viewer source shows
nested poses, interpolation and independent timed effects, but comparable
Prism idle playback was not observed. Motion and procedural effects are
original. No MGG or MyCreativeFX assets were used; MyCreativeFX game
redistribution terms remain unverified.

## Motion and rig
The separate `Animations/idle.json` loops over 144 frames at 24 fps (six
seconds), with matching endpoints. Head, arms and tail move in staggered
phases; root, torso and legs remain at rest. Existing core glints and refraction
shader remain. Personality, attack, hurt, inline legacy fallback and inherited
shared ash defeat are unchanged.

The rig uses cutouts and separate seam overlays. A local rest-pose alpha audit
within 30 pixels of configured pivots found zero direct parent-child overlap at
head, shoulder and arms. Pivots may be offset from actual seams and overlays
were not measured, so this neither proves gaps nor continuity. Torso and hips
are separate root children; tail also attaches to root. No art or pivot repair
was made; small rotations cannot repair artwork. Review both facings, neck,
shoulders, arms, waist, tail base and feet on PC; repair if needed.

## Effects and testing
An idle-only rainbow refraction ring and glints are drawn behind the figure,
sampled from the idle clock. The floor uses an estimated actor origin rather
than verified foot contact. The auto-flex timer may interrupt the six-second
loop. Static checks cover split registration, loop endpoints, planted controls,
hierarchy, state scope and preserved clips, not runtime or visuals. No Godot,
headless engine or screenshots were run. Review both facings, seams, loop,
floor, auto-flex, shared ash defeat and revival on PC.
