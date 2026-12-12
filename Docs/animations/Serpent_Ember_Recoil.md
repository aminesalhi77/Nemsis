# Ember Serpent — Ember Recoil hurt

## Intent and reference
A living Ember Serpent reacts with a sharp neck/body recoil and delayed tail,
then recovers; this is not a mutant-specific death. The MGG Animator skill was
reread. Inspected viewer source shows timed nested poses and separate effects,
but no comparable dragon hurt playback was observed. The choreography and
procedural sparks are original. No MGG or MyCreativeFX assets were used;
MyCreativeFX game redistribution terms remain unverified.

## Timing and rig
`Animations/hurt.json` is 24 frames / 24 fps. Frames 0–4 recoil sharply;
4–10 carry the tail and begin a counter-motion; 10–24 settle. Body 3, tail and
neck drive the same continuous UV surface as idle, flex and four catalog
attacks. The previous cutout hurt effect is hidden with its cutout artwork; a
new brief dark-orange arc and sparks use the existing inverse-mapped estimated
snout anchor (1145,310 in source pixels). This is not guaranteed to align with
the actual impact location. It is cosmetic and deals no damage.

The 2D surface cannot truly articulate the head/jaw or guarantee natural weight;
it was not visually approved. Static warp checks cannot prove visual continuity,
footing, both-facing effect placement or a convincing reaction. The inherited
shared ash defeat remains unchanged and still switches to existing cutout art,
which may pop. A rapid repeated hurt may not restart the playing state; shared
combat behavior was not changed in this animation step.

## Verification
Offline checks cover separate registration, preserved clips, timing, scoped
spark/anchor, sampled warp and shared defeat routing. They cannot validate
shader compilation, runtime, effect position, interruptions or revival. No
Godot, headless engine or screenshots were run. Review both facings, impact,
rapid hits, attack interruption, surface/defeat transition and revival on PC.
