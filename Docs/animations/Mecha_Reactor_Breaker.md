# Mecha — Reactor Breaker (Mecha melee attack)

## Intent and reference
Mecha winds up its claw, drives toward the opponent and delivers a reactor
strike before returning home. The MGG animation skill was reread. Inspected
viewer source illustrates nested poses, transport and timed effects, but
comparable Mecha attack playback was not observed. Motion and procedural VFX
are original. No MGG or MyCreativeFX assets were used; MyCreativeFX game
redistribution terms remain unverified.

## Motion and combat
The dedicated `Animations/attack_mecha.json` is 48 frames at 24 fps. Frames
0–10 gather; travel starts at 11; release and the director's one contact occur
at 22; follow-through holds until recovery at 29; remaining frames return home
and settle. Root, torso, shoulder and legs stay fixed locally, while shared
choreography translates the whole actor to the target and back. There are no
authored footsteps, so sliding is possible. Fist follows arm and mounted gears
follow their parents. Idle, personality, hurt, inline legacy fallback,
HUD/camera and shared ash timeline remain unchanged.

The sampled `fist_r` socket `[25,25]` and actual strike contact are not visually
verified. A prior alpha audit found no direct parent-child overlap near head,
shoulder, arm, fist and gear pivots. Pivots may be away from seams and overlays
were not measured; this neither proves gaps nor continuity. No art or rig
repair was made. Review both facings, gear mounts, neck, shoulder, wrist, hips,
feet, contact and movement on PC; repair if needed.

## Effects and verification
Existing charge, fist trail and target impact remain. A cyan launch ring uses
the home anchor at travel start; hexagonal rings and fragments appear at the
target contact point. New effects require Mecha identity and
`mecha_reactor_breaker` style, leaving fallback, Diver and King unchanged.
Launch floor and target contact placement are unverified. Effects are cosmetic.

Static checks cover split registration, preserved clips, scoped timed effects,
hierarchy and melee/single-contact contracts, not runtime or visuals. No
Godot, headless engine or screenshots were run. PC review must include both
facings, seams, footsteps/sliding, strike contact, VFX, HUD/zoom, interruption,
return home, shared ash defeat and revival.
