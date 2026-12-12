# Ember Serpent — Celestial Coil (Aether)

## Intent and reference
The existing side-facing, dark-orange Chinese-style dragon coils and sends a
pale blue-and-gold Aether surge, visually distinct from its Pyro breath and
Umbra orb. The MGG Animator skill was reread; inspected viewer source shows
coordinated nested poses, movement and separate effects, but no comparable
dragon attack playback was observed. This performance and procedural effects
are original; no MGG or MyCreativeFX assets were used and MyCreativeFX game
redistribution terms remain unverified.

## Timing, rig and integration
The dedicated `Animations/attack_aether.json` is 96 frames / 24 fps. Frames
0–28 coil and charge; frame 29 releases; frame 47 reaches the defender and the
existing director sends one contact; frame 51 ends sustain; frames 51–96
counter-sway and settle. Ranged delivery stays at home. Other clips, existing
camera/HUD and damage handling, and the shared inherited ash defeat are intact.

Aether now uses the continuous idle/Pyro/Umbra surface. Body 3, tail and neck
control bounded 2D warp; it does not articulate the jaw or form a true 3D coil.
The mouth socket inverse-maps the original jaw joint (1042,320) plus tip (70,0)
at each requested animation time. It is an estimate of the visible mouth, not
visually verified. The surface itself was not fully approved; it can stretch or
look too subtle. Defeat and the legacy fallback attack still use cutout art, so transitions may pop.

## Effects and verification
Existing blue-gold charge, light strands, rings and target burst remain. A new
short blue-gold launch ring and sparks expand around the existing attacker
`feet` presentation anchor (`actor.global_position`), not the defender. Actual
floor alignment is unverified. The target burst is at a torso-height aim point,
not a ground anchor; effects do not deal damage.

Static tests cover split clip registration, other clips, timing, scope, sampled
warp/inverse-mouth math and ranged/single-contact contracts. They do not prove
shader compilation, continuity, anchor positions, runtime transitions or visual
quality. No Godot, headless engine or screenshots were run. PC review should
cover both facings, mouth, ring and target alignment, attacks/hurt interruptions,
HUD/zoom restoration, a single damage event and shared defeat/revival.
