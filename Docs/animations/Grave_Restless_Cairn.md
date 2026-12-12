# Gravebound — Restless Cairn (idle)

## Intent and reference
A hunched, root-covered corpse carrying a gravestone slowly surveys the arena;
its arms and tail drift as grave energy stirs. The MGG animation skill was
reread. Inspected viewer source illustrates nested poses, interpolation and
independent timed effects, but comparable Gravebound idle playback was not
observed. Motion and procedural effects are original. No MGG or MyCreativeFX
assets were used; MyCreativeFX game redistribution terms remain unverified.

## Motion and rig
The dedicated `Animations/idle.json` loops over 168 frames at 24 fps (seven
seconds), with matching endpoints. Skull, arms and tail move in staggered
phases; claws follow their parent arms. Root, torso, legs and shoulders remain
at rest; the gravestone stays attached to the shoulder without an independent
rotation. Existing grave wisps and dust remain. Flex, attacks, hurt, legacy
fallback and inherited shared ash defeat are unchanged.

The rig uses cutouts and separate seam overlays. A local rest-pose alpha audit
within 30 pixels of configured pivots found zero direct parent-child overlap at
head, shoulders, gravestone, arms and claws. Pivots may be offset from actual
seams and overlays were not measured, so this neither proves gaps nor
continuity. No art or pivot repair was made; small rotations cannot repair
artwork. Review both facings, neck, shoulders, slab attachment, elbows, claws,
hips and tail base on PC; repair if needed.

## Effects and testing
An idle-only broken violet grave ring and motes are drawn behind the figure,
sampled from the idle clock. The floor uses an estimated actor origin rather
than verified foot contact. The auto-flex timer may interrupt the seven-second
loop. Static checks cover split registration, loop endpoints, planted controls,
hierarchy, state scope and preserved clips, not runtime or visuals. No Godot,
headless engine or screenshots were run. Review both facings, seams, loop,
floor, auto-flex, shared ash defeat and revival on PC.
