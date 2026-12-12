# Abyssal Diver — Pressure Watch (idle)

## Intent and reference
The coral-encrusted pressure suit stands watch with planted boots, a searching
helmet and offset arm pulses. The MGG animation skill was reread. Inspected
viewer source illustrates nested poses, interpolation and independent timed
effects, but comparable diver idle playback was not observed. Motion and
procedural effects are original. No MGG or MyCreativeFX assets were used;
MyCreativeFX game redistribution terms remain unverified.

## Motion and rig
The dedicated `Animations/idle.json` loops over 144 frames at 24 fps (six
seconds), with matching endpoints. Helmet/head and arms move on staggered
phases; the claws follow their parent arms. Root, torso, legs and shoulders
remain at rest, with no independent claw translation. The pressure-suit art
has cutout parts and existing seam overlays; no art or pivot repair was made.
Flex, attacks, hurt, legacy fallback, existing ambience and inherited shared
ash defeat remain unchanged.

A local rest-pose alpha audit within 30 pixels of configured pivots found zero
direct parent-child overlap at the head, shoulders, arms and claws. Pivots may
be offset from the actual seams and the separate overlays were not measured,
so this neither proves gaps nor continuity. Small rotations do not repair art.
Review both facings, helmet/neck, shoulders, elbows, wrists, hips and boots on
PC; repair artwork or rig if disconnected.

## Effects and limitations
Existing helmet glow and bubbles remain. An idle-only looping aqua floor ripple
and bubbles are drawn behind the art from the idle clock. Floor placement uses
an estimated actor origin, not verified boot contact. The auto-flex timer can
interrupt the six-second loop. Static checks cover registration, matching loop
endpoints, planted tracks, hierarchy, state scope and preserved clips; they do
not prove runtime or visuals. No Godot, headless engine or screenshots were
run. PC review must include both facings, seam continuity, floor placement,
loop, auto-flex, shared ash defeat and revival.
