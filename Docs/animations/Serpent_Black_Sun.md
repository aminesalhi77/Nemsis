# Ember Serpent — Black Sun (Umbra)

## Identity and reference
The existing dark-orange, side-facing Chinese-style dragon gathers and launches
a detached black-violet ember-sun rather than another continuous flame stream.
The MGG Animator skill was reread; inspected viewer source illustrates
coordination of nested motion, transport and timed effects, but no comparable
dragon attack playback was observed. This choreography and procedural effects
are original. No MGG or MyCreativeFX assets were used; MyCreativeFX game
redistribution terms remain unverified.

## Timeline and rig
The separate `Animations/attack_umbra.json` runs 120 frames at 24 fps. Frames
0–47 coil and charge, frame 48 releases, frame 72 is the existing director's
single contact, and frames 72–120 counter-sway and settle. Ranged delivery
remains at home; the attack's label, gene, socket, timing, HUD/camera and
combat damage handling remain unchanged. The other three attacks, legacy
fallback, personalities and shared ash defeat are untouched.

The continuous idle/Pyro surface also renders Umbra. Body 3, tail and neck
control a bounded 2D warp; jaw opening and true 3D coiling cannot be represented.
The mouth socket at arbitrary sampled time inverse-maps source jaw joint
(1042,320) plus tip (70,0). It is an approximate visible mouth location. The
projectile samples the mapped release socket, and flies toward the target; the
surface and mouth alignment were not visually approved. Defeat and the legacy fallback attack
still switch to cutouts and may pop or show gaps. Review both facings and all
transitions on PC.

## VFX and verification
The existing scoped dark orb, curling flames, smoke trail and target burst stay;
new violet-and-orange launch rings and sparks expand around the existing
attacker `feet` presentation anchor (`actor.global_position`). This is an arena
effect, but its actual floor alignment requires PC review. The target burst uses
a torso-height aim point, not a defender-floor anchor. Effects do no damage.

Static tests verify separate clip registration, timing, preserved other clips,
projectile endpoint math, scope, sampled surface Jacobian and mouth inverse.
They cannot validate engine shader compilation, real positions, rendering,
contact, continuity, interruptions, shared defeat or revival. No Godot,
headless engine or screenshots were run. Test those cases on PC, including one
damage event and HUD/camera restoration.
