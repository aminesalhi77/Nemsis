# Prism — Facet Jolt (hurt)

## Intent and reference
The small rainbow-crystal creature absorbs a hit with a quick head and arm jolt;
its tail follows and the figure settles. It does not break apart or die. Prism
is distinct from Crystalline Sovereign. The MGG animation skill was reread.
Inspected viewer source illustrates nested poses and timed effects, but
comparable Prism hurt playback was not observed. Motion and procedural effects
are original. No MGG or MyCreativeFX assets were used; MyCreativeFX game
redistribution terms remain unverified.

## Motion and rig
The dedicated `Animations/hurt.json` is 22 frames at 24 fps, non-looping.
Frames 0–4 recoil, 4–11 follow through and counter, and 11–22 settle. Root,
torso and legs remain fixed locally; head, arms and tail rotate modestly.
Idle, personality, attack, inline legacy fallback and inherited shared ash
defeat remain unchanged.

The prior local alpha audit found no direct parent-child overlap within 30
pixels of head, shoulder and arm pivots. Pivots may be offset from actual seams
and seam overlays were not measured; this neither proves gaps nor continuity.
Torso, hips and tail are separate root children. No artwork or rig repair was
made; small rotations cannot repair art. Review both facings, neck, shoulders,
arms, waist and tail base on PC; repair if needed.

## Effects and limitations
Existing hurt-reactive core glints and refraction shader remain. A brief
rainbow facet burst appears behind Prism only during hurt, centered from master
size rather than an actual hit point; it may be obscured. Effects are cosmetic
and do not deal damage. Rapid consecutive hits may not restart the hurt state
and need PC testing.

Static checks cover separation, timing, hierarchy, state scope, preserved clips
and shared defeat, not engine behavior or visual quality. No Godot, headless
engine or screenshots were run. On PC review both facings, effect placement,
seams, repeated hits, interruption, return to idle, shared defeat and revival.
