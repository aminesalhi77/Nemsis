# Dread Cavalier — Graveyard Stampede (Terra)

## Intent and reference
The existing skeletal rider on a spectral horse calls a ground-traveling
stampede; this is the Terra ground wave, not the Aether melee gallop. The MGG
Animator skill was reread: inspected public viewer source demonstrates
coordinated nested poses, transport and timed effects, but no comparable
mounted stampede playback was observed. Motion and procedural effects are
original. No MGG or MyCreativeFX assets were used; MyCreativeFX redistribution
terms remain unverified.

## Motion and integration
The dedicated `Animations/attack_terra.json` is 60 frames at 24 fps. Frames
0–17 lift the source artwork's already-raised foreleg and gather; frame 18
releases the wave; frame 30 reaches the defender's ground point and the existing
director sends one contact; frames 30–60 settle. `ground_wave` delivery keeps
the actor at home. Root, horse body, other legs, rider torso and scythe tracks
stay at rest; the raised foreleg, horse neck/head and secondary parts move.
Other clips, legacy fallback, camera/HUD, damage handling and inherited shared
ash defeat remain unchanged.

The wave begins at the actor's home presentation point, not a sampled hoof.
The rig consists of cutouts. A rest-pose audit found no parent/child alpha
overlap within 30 pixels of several configured rider, shoulder, grip, horse
neck/head and leg pivots. Pivots may be offset from actual seams; this neither
proves a visible gap nor proves continuity. No art/rig repair was made. Review
the raised leg, hoof motion, joints, scythe grip, rider seat and both facings
on PC, correcting artwork or pivots if parts disconnect.

## VFX and verification
Existing ground-wave, grave faultline, stampede dust/rings and target impact
remain. A violet spectral hoof-shaped arc and motes now appear with each
individually timed stampede segment, scoped to Cavalier Terra. Home and target
ground anchors, hoof contact and floor placement are not visually verified;
VFX are cosmetic and do not deal damage.

Static checks cover clip separation, other clips, timing, identity/gene scope,
wave scheduling and ground-wave/single-contact contracts. They cannot prove
rendered continuity, floor alignment, impact, interruption or actual gameplay.
No Godot, headless engine or screenshots were run. PC review should include
both facings, wave timing and direction, joints, HUD/zoom, damage contact,
return to idle, shared ash defeat and revival.
