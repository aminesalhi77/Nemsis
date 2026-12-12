# Umbra — Abyssal Maw (Umbra ranged attack)

## Intent and reference
Umbra gathers darkness at its chest and sends a maw-shaped surge toward the
opponent while staying at home. The MGG animation skill was reread. Inspected
viewer source illustrates nested poses, transport and timed effects, but
comparable Umbra attack playback was not observed. Motion and procedural VFX
are original. No MGG or MyCreativeFX assets were used; MyCreativeFX game
redistribution terms remain unverified.

## Motion and combat
The dedicated `Animations/attack_umbra.json` is 56 frames at 24 fps. Frames
0–16 gather, release occurs at 17, the surge reaches the target and the
director sends one contact at 28, sustain ends at 33 and remaining frames
settle. Ranged delivery keeps the actor at home. Root, torso, shoulders and
legs remain fixed locally; head, arms, cape and tail counter. Idle,
personality, hurt, inline legacy fallback, HUD/camera and shared ash timeline
remain unchanged.

The sampled torso socket `[55,-100]` is an estimate, not a verified chest
emitter. Attacker feet are an estimated floor anchor; ranged targets are
torso-height rather than defender floor. A prior alpha audit found no direct
parent-child overlap near head, shoulder, arm, fist and cape pivots. Pivots may
be away from seams and overlays were not measured; this neither proves gaps
nor continuity. No artwork or rig repair was made. Review both facings, neck,
shoulders, arms, wrists, cape, hips, tail and emitter on PC; repair if needed.

## Effects and verification
Existing Umbra charge, surge and target impact remain. A violet release ring
appears at the attacker feet anchor, while jaw-like arcs and motes follow the
advancing surge endpoint. The arcs are VFX, not an articulated mouth. New VFX
require Umbra identity and `umbra_abyssal_maw` style, leaving legacy fallback
unchanged. Effects are cosmetic and do not deal damage. The endpoint is sampled
interpolation, not a simulated projectile or defender-floor effect.

Static checks cover separation, preserved clips, scoped VFX, timing, hierarchy
and ranged/single-contact contracts, not runtime or visuals. No Godot,
headless engine or screenshots were run. PC review should include both facings,
seams, socket, floor, surge direction and contact, HUD/zoom, interruptions,
return to idle, shared ash defeat and revival.
