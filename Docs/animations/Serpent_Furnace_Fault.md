# Ember Serpent — Furnace Fault (Terra)

## Intent and reference
The existing side-facing, dark-orange Chinese-style dragon coils and drives a
trail of molten earth eruptions toward the defender. This is a Terra ground wave,
not another ranged breath. The MGG Animator skill was reread. Inspected public
viewer source shows coordinated pose, movement and timed effects; no comparable
dragon attack playback was observed. Choreography and procedural effects are
original. No MGG or MyCreativeFX assets were used; MyCreativeFX game
redistribution terms remain unverified.

## Timing, rig and integration
`Animations/attack_terra.json` is 96 frames at 24 fps. Frames 0–29 coil and
charge; frame 30 releases a sequential ground wave; frame 47 reaches the target
ground point and the existing director sends one contact; frames 47–96
counter-sway and settle. `ground_wave` delivery stays at home. Timing, selected
gene, HUD/camera and damage routing are unchanged. Other clips and shared ash
defeat are untouched.

The continuous surface now renders all four catalog attacks as well as idle and
flex. Body 3, tail and neck drive the bounded 2D warp; it does not articulate
jaws or create true 3D coiling. The jaw socket is mapped for consistency but
this wave is emitted from the actor's home ground anchor, **not a sampled claw
or jaw contact**. The surface was not visually approved; stretching, apparent
weight and attack connection require PC review. Defeat and the legacy fallback
still use cutouts and may pop at transition.

## VFX and verification
The existing attacker-to-target sequence of timed rocks, smoke, floor rings and
target eruption remains; new molten sparks accompany each independently timed
wave segment. The target ground point and attacker home are presentation
anchors; actual placement versus drawn feet/floor is unverified. Effects do not
deal damage. Static tests cover split registration, timing, old clips, routing,
wave scheduling, single-contact contract and sampled UV warp/inverse. They
cannot prove shader compilation, contact, real floor positions or rendered
continuity. No Godot, headless engine or screenshots were run. PC review should
include both facings, wave direction and connection, target impact, HUD/camera,
interruptions, one damage event, hurt, shared defeat and revival.
