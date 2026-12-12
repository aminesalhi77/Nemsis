# Ember Serpent — Cinder Curiosity personality flex

## Intent and reference
The existing dark-orange Chinese-style dragon notices a cinder near its snout,
follows it and watches it float away. This is a personality action, not an
attack or a literal muscle flex. The MGG Animator skill was reread: inspected
viewer source demonstrates time-sampled nested poses and separate effects, but
no comparable dragon flex playback was observed. Motion and effects are
original. No MGG or MyCreativeFX assets were used; MyCreativeFX redistribution
terms remain unverified.

## Timing and surface
The separate `Animations/flex.json` runs 120 frames / 24 fps, non-looping.
Frames 0–24 dip toward the ember, 24–54 follow it, 54–90 let it drift and fade,
and 90–120 settle. Body 3, tail and neck drive the existing continuous idle
shader in this state too; the idle-to-flex transition does not switch to cutout
body pieces. It is still a 2D UV deformation: jaw and head do not truly
articulate, coil depth is not represented, and the movement may be too subtle
or look like a stretched image. The original idle surface was not visually
approved. It stays side-facing and local to its position.

The cosmetic orange cinder and motes are independently drawn at an approximate
snout point (1145,310 in source pixels), inverse-mapped by the same UV formula.
The visual snout anchor and sprite-layer interaction are estimates, not verified
contact. Existing cutout-attached flex embers are hidden while this surface is
visible. The Pyro, Umbra and Aether attacks also use the continuous surface; other attacks and hurt
still use the older cutout rig and can pop or separate at transitions. No gameplay, attack damage, or inherited
shared ash defeat is changed.

## Verification
Static guards cover separate clip registration, existing clip preservation,
clock, state routing, sampled fold and snout-mapper math. They cannot validate
shader compilation, the rendered anchor, facing, continuity, animation quality,
interruptions or defeat/revival. No Godot, headless engine or screenshots were
run. On PC review both facings, loop/flex transition, approximate cinder origin,
interruption by attack/hurt/defeat, revival, and whether the motion reads.
