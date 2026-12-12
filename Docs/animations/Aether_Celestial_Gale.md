# Aether — Celestial Gale (Aether ranged attack)

## Intent and reference
Aether gathers light at its chest and sends a sweeping celestial gale toward the
opponent while staying at home. The MGG animation skill was reread. Inspected
viewer source illustrates nested poses, transport and timed effects, but
comparable Aether attack playback was not observed. Motion and procedural VFX
are original. No MGG or MyCreativeFX assets were used; MyCreativeFX game
redistribution terms remain unverified.

## Motion and combat
The dedicated `Animations/attack_aether.json` is 56 frames at 24 fps. Frames
0–16 gather, release occurs at 17, the gale reaches the target and the director
sends one contact at 28, sustain ends at 32 and remaining frames settle. Ranged
delivery keeps the actor at home. Root, torso and legs remain fixed locally;
head, hair, scarf, arms and tail counter. Idle, personality, hurt, inline
legacy fallback, HUD/camera and shared ash timeline remain unchanged.

The sampled torso socket `[50,-35]` is an estimate, not a verified chest
emitter. Attacker feet are an estimated floor anchor; ranged targets are
torso-height rather than defender floor. A prior alpha audit found no direct
parent-child overlap near head, hair, scarf and arm pivots. Pivots may be away
from seams and overlays were not measured; this neither proves gaps nor
continuity. No artwork or rig repair was made. Review both facings, hair, neck,
scarf, arms, hips, tail and emitter on PC; repair if needed.

## Effects and verification
Existing Aether charge, gale and target impact remain. A pale-blue release
ring appears at the attacker feet anchor, while curved arcs and stars follow
the advancing gale endpoint. New VFX require Aether identity and
`aether_celestial_gale` style, leaving the legacy fallback unchanged. Effects
are cosmetic and do not deal damage. The endpoint is sampled interpolation,
not an independently simulated projectile or a defender-floor effect.

Static checks cover separation, preserved clips, scoped VFX, timing, hierarchy
and ranged/single-contact contracts, not runtime or visuals. No Godot,
headless engine or screenshots were run. PC review should include both facings,
seams, socket, floor, gale direction and contact, HUD/zoom, interruptions,
return to idle, shared ash defeat and revival.
