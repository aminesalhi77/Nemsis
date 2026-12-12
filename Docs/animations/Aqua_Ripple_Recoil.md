# Aqua — Ripple Recoil (hurt)

## Intent and reference
Aqua takes an immediate head-and-arm jolt; its gills and tail follow, then it
settles without dropping the floating orb. The MGG animation skill was reread.
Inspected viewer source illustrates nested poses and timed effects, but
comparable Aqua hurt playback was not observed. Motion and procedural effects
are original. No MGG or MyCreativeFX assets were used; MyCreativeFX game
redistribution terms remain unverified.

## Motion and rig
The dedicated `Animations/hurt.json` is 18 frames at 24 fps, non-looping.
Frames 0–3 recoil, 3–9 follow and counter, and 9–18 settle. Root, torso and
legs remain fixed locally; head, arms, gills and tail rotate modestly. Orb
remains parented to arm_l. Idle, personality, attacks, inline fallback and
shared ash timeline remain unchanged.

The prior local alpha audit found no direct parent-child overlap within 30
pixels of head, gill and arm pivots. Pivots may lie away from actual seams and
seam overlays were not measured; this neither proves gaps nor continuity. No
art or rig repair was made. Review both facings, neck, gills, arms, waist, tail
and orb placement on PC; small rotations do not repair artwork.

## Effects and limitations
Existing ambient bubbles and water shader remain. A hurt-only cyan ripple and
spray is drawn behind Aqua at an estimated master-size center, not the actual
impact point; it may be obscured. Effects are cosmetic and deal no damage.
Rapid consecutive hits may not restart hurt and need PC testing. Aqua's
existing water shader also fades the body during defeat; whether it conflicts
with the shared ash-only presentation needs PC review and is not changed here.

Static checks cover separation, timings, hierarchy, effect scope, preserved
clips and shared ash timeline, not engine behavior or visual quality. No Godot,
headless engine or screenshots were run. Review both facings, joints, orb,
effect placement, repeated hits, interruption, return to idle, shared defeat
and revival on PC.
