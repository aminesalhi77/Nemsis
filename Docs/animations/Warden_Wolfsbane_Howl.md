# Wolfskin Warden — Wolfsbane Howl

## Intent and reference
This is the existing Epic human warrior's Umbra ranged attack. Beneath his wolf
pelt he draws back and projects a spectral pressure wave, rather than breathing
flame or approaching the opponent. No howl audio is added. The MGG animation
skill was reread; inspected source illustrates separate nested motion, transport
and timed effects, but no comparable howl playback was viewed. These poses and
procedural effects are original. No third-party assets were used; MyCreativeFX
redistribution terms remain unverified.

## Rig, timing and gameplay
The separate `Animations/attack_umbra.json` lasts 64 frames at 24 fps. Frames
0–20 gather, release is frame 24, the wave reaches the target and the director's
single contact signal fires at 34, sustain ends at 42, and recovery ends at 64.
Ranged MoveChoreography leaves the actor at home; HUD/camera and damage remain
controlled by existing combat code. The cowl follows head → torso, and the sword
follows hand → forearm → upper arm → torso. No independent root, hip, leg,
boot, cowl or sword tracks are authored; pelt and hair lag the torso.

The prior alpha audit warned about neck, cowl, pelt and sword grip pivots, and
the torso/hip waist is a separate-root seam. Restrained channels and parenting
are not a repair or proof of connection. Inspect both facings and the entire
motion on PC; fix art/rig if joints open. The head-local emission point was
changed from [-198, -180] to [-100, -150] as a source-art-based estimate toward
the cowl snout. Its actual alignment to the moving mouth is **not verified**.

## Effects and verification
A violet charge gathers at the head socket; layered dark smoke and repeated
expanding pressure arcs travel no farther than the current wavefront. At contact
a shadow-ring burst, smoke and drifting fragments appear around the target.
VFX are identity/style scoped, sampled on the director's clock, visual only and
removed on interruption or completion. They do not implement damage or audio.

Static checks validate separate loading, selected gene, ranged delivery, timing,
parentage, bounded channels and untouched other clips. They cannot establish
runtime import, actual sound, emission placement, continuity, readability, damage,
HUD/camera behavior or visual quality. No Godot, headless engine or screenshots
were used. PC review should check both facings, socket alignment, continuity,
arrival and contact, interruptions, defeat/revival and effect visibility.
