# Dread Cavalier — Spectral Recoil (hurt)

## Intent and reference
A hit ripples through the spectral horse and its mounted rider without becoming
a separate death. The horse's neck responds first, then its head, rider's head,
mane, cloak and tail lag, counter and settle. The MGG animation skill was
reread; the inspected viewer source demonstrates separate timed clips, nested
transforms and effects, but comparable mounted hurt playback was not observed.
This motion and procedural effect are original. No MGG or MyCreativeFX assets
were used; MyCreativeFX game redistribution terms remain unverified.

## Motion and rig
The separate `Animations/hurt.json` lasts 24 frames at 24 fps. Frames 0–4
quickly recoil, 4–10 propagate through the head and loose details, and 10–24
rebound and settle. Root, horse body, rider torso, legs and scythe chain stay
at rest; the head and secondary cutouts rotate at most five degrees. This
reduces disturbance of the rider seat and weapon grip but does not ensure a
connected silhouette. The shared inherited ash defeat and all other clips are
unchanged.

The alpha audit previously found no local parent-child overlap near multiple
configured horse, rider and grip pivots. Pivots may be offset from actual
seams, so this is not proof of either separation or continuity. No artwork or
rig repair was made. On PC check both facings, horse neck/head, rider neck,
seat, cloak, weapon grip and transition to idle/defeat; repair if needed.

## Effect and limitations
A brief violet ripple and flecks are drawn behind the body, sampled only while
hurt is active. The center is estimated from master dimensions, not the actual
hit point or a deformed surface anchor; much may be occluded by the character.
It is cosmetic and does not apply damage. The ambient effects remain separate.
The hurt state may not restart on rapid repeated hits; PC testing is needed.

Static checks cover split registration, other clips, the sampled effect's
identity/state scope, timings, hierarchy and shared defeat. They cannot prove
runtime playback, seams, placement, or visual quality. No Godot, headless
engine or screenshots were run. Test both facings, repeated hits, interruption,
return to idle, shared defeat and revival on PC.
