# Ember Serpent — Ember Serpent Breath (Pyro)

## Identity and reference
This existing dark-orange Chinese-style dragon coils and exhales a sustained
ranged flame, not a lunge. The MGG Animator skill was reread; public viewer
source illustrates separate poses, transport and timed VFX, but no comparable
dragon attack playback was observed. The choreography and procedural effects
are original. No MGG or MyCreativeFX assets were incorporated; MyCreativeFX
game redistribution terms remain unverified.

## Timing, rig and integration
The separate `Animations/attack_pyro.json` runs 72 frames at 24 fps. Frames
0–22 gather pressure and coil; frame 23 releases; frame 36 reaches the target
and the existing director sends one contact; frame 48 ends sustain; 48–72
counter-sways and settles. Ranged delivery keeps the actor at home. The legacy
inline attack, the other three catalog attacks, HUD/camera and damage routing
remain unchanged; no new damage is issued by visual code.

The idle/flex continuous master surface now also renders this attack. Body 3,
tail and neck are the only warp controls; the head/jaw cannot truly articulate.
The Pyro jaw socket is inverse-mapped at the requested animation time from the
existing source jaw joint (1042,320) plus tip (70,0), rather than from the hidden
cutout. All four catalog attacks now use the continuous surface and mapped jaw socket; Terra’s ground wave begins at home, not at the jaw.
The anchor is only an estimate of the visible mouth and must be PC checked.
The visible surface was not previously approved: UV warping cannot promise a
convincing coil, natural flame origin, no stretching or perfect continuity.

## VFX and verification
Existing attack-scoped dark-orange charge, smoke, flame stream and target burst
remain. New short low heat rings and sparks expand at release around the
attacker's `feet` presentation anchor (`actor.global_position`); they have no
gameplay impact. The anchor may not match the actual drawn feet/floor. Target
impact remains centered on the torso-height aim point, not defender ground.

Static checks cover separate registration, unchanged clips, timing, scoped
floor effect, sampled warp and inverse-socket math. They cannot prove engine
shader compilation, actual attachment, contact, effect placement or rendered
quality. No Godot, headless engine or screenshots were run. Review both facings,
flame origin, ring placement, continuous-to-cutout transitions, camera/HUD,
interruptions, one damage contact and shared ash defeat/revival on PC.
