# Mecha — Circuit Jolt (hurt)

## Intent and reference
Mecha takes an immediate head-and-arm jolt; its mounted gears counter-rotate,
then it settles without breaking apart. The MGG animation skill was reread.
Inspected viewer source illustrates nested poses and timed effects, but
comparable Mecha hurt playback was not observed. Motion and procedural effects
are original. No MGG or MyCreativeFX assets were used; MyCreativeFX game
redistribution terms remain unverified.

## Motion and rig
The dedicated `Animations/hurt.json` is 20 frames at 24 fps, non-looping.
Frames 0–3 recoil, 3–10 follow and counter, and 10–20 settle. Root, torso,
shoulder and legs remain fixed locally; head, arms and gears rotate modestly.
Fists follow arms, head gear follows head, and shoulder gear follows shoulder.
Idle, personality, attack, inline legacy fallback and inherited shared ash
timeline remain unchanged.

The prior local alpha audit found no direct parent-child overlap within 30
pixels of head, shoulder, arm, fist and gear pivots. Pivots may lie away from
seams and seam overlays were not measured; this neither proves gaps nor
continuity. No artwork or rig repair was made. Review both facings, neck,
shoulder, wrists, gear mounts and hips on PC; small rotations do not repair art.

## Effects and limitations
Existing hurt-reactive reactor flicker and sparks remain. A brief hurt-only
cyan circuit ripple appears behind Mecha, centered from master size rather than
the actual hit point; it may be obscured. Effects are cosmetic and deal no
damage. Rapid consecutive hits may not restart hurt and need PC testing.

Static checks cover separation, timing, hierarchy, effect scope, preserved
clips and shared ash timeline, not engine behavior or visual quality. No Godot,
headless engine or screenshots were run. On PC review both facings, joints,
effect placement, repeated hits, interruption, return to idle, shared ash
defeat and revival.
