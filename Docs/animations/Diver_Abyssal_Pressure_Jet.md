# Abyssal Diver — Abyssal Pressure Jet (Aqua)

## Intent and reference
The armored deep-sea diver braces its large claw and fires a ranged pressure jet.
The MGG animation skill was reread; the inspected viewer source illustrates
nested poses, transport and timed effects, but comparable diver attack playback
was not observed. Motion and procedural effects are original. No MGG or
MyCreativeFX assets were used; MyCreativeFX redistribution terms remain
unverified.

## Motion and combat integration
The dedicated `Animations/attack_aqua.json` is 60 frames at 24 fps. Frames
0–17 brace; release is 18; the stream reaches its target and the existing
director emits one contact at 30; sustain ends at 34; remaining frames settle.
Ranged choreography keeps the actor at home. Root, torso, legs and shoulders
stay at rest locally; arm rotations carry their child claws without independent
claw translation. The other catalog attacks, inline legacy fallback, HUD,
camera and inherited shared ash defeat remain unchanged.

The sampled claw socket `[50,15]` is an estimate, not a verified nozzle; it
moves during follow-through. The attacker feet anchor is not verified ground,
and ranged targets are torso-height rather than defender-floor points. A prior
local alpha audit found no direct parent-child overlap near head, shoulder, arm
and claw pivots. Pivots may be away from seams, and separate seam overlays were
not measured; this neither proves gaps nor continuity. No art repair was made.
Review both facings, helmet, arm/claw seams, nozzle and floor alignment on PC.

## Effects and testing
Existing charge, water surge, diver jet and target impact remain. A short aqua
release ring and bubbles expand around the actor feet anchor; bright bubbles
follow the advancing stream end. New effects require Abyssal Diver identity and
`diver_pressure_jet` style, so the inline Aqua fallback is unaffected. Effects
are cosmetic and do not deal damage.

Static checks cover clip separation, preserved clips, scoped VFX, timing,
hierarchy and ranged/single-contact contracts, not actual playback or visuals.
No Godot, headless engine or screenshots were run. PC review must include both
facings, nozzle and jet alignment, floor placement, HUD/zoom, contact timing,
interruptions, return to idle, shared ash defeat and revival.
