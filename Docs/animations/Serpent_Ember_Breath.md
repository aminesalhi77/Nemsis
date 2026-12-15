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

## Dedicated native redesign — unmerged, awaiting PC review
This attack now calls its own `EmberSerpentBreathVFX.gd`, C phase sampler,
C++ binding and `EmberSerpentBreath.gdshader`. The bounded shader deforms its
orange flame edge and internal rolling heat continuously, with a jaw charge,
contact glow and moving embers. The old controller, composer and impact mapping
are retained in `Backups/EmberSerpentBreath_PreNative/`. Its distinct style is
not a recolor or reuse of Sovereign's voidflame. The continuous body surface,
other attack animations, ranged delivery, release 23, contact 36, sustain 48,
and existing single gameplay hit are unchanged. The shader does no damage.

The rig's continuous-surface jaw socket is sampled but remains an estimate of
the visible mouth. The old feet-anchored release ring is suppressed with the
old composer, rather than claiming an unverified ground connection. Linux native
builds/eager loading, C timing/linkage tests, static GDScript parsing and shader
interface checks do not establish Godot compilation, flame quality, alignment,
1440p appearance or performance. Review both facings, mouth attachment, contact,
effects toggle, interruption and cost on PC. The mobile path skips fine noise;
that is not a performance or compatibility guarantee. Back up saves, rebuild the
native extension and restart Godot before testing the Pyro attack in the studio.
