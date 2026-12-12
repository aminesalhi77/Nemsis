# Aether — Starlight Recoil (hurt)

## Intent and reference
Aether takes an immediate head-and-arm jolt; hair, scarf and tail follow, then
it settles. The MGG animation skill was reread. Inspected viewer source
illustrates nested poses and timed effects, but comparable Aether hurt playback
was not observed. Motion and procedural effects are original. No MGG or
MyCreativeFX assets were used; MyCreativeFX game redistribution terms remain
unverified.

## Motion and rig
The dedicated `Animations/hurt.json` is 22 frames at 24 fps, non-looping.
Frames 0–4 recoil, 4–11 follow and counter, and 11–22 settle. Root, torso and
legs remain fixed locally; head, hair, scarf, arms and tail rotate modestly.
Hair follows head; scarf and arms follow torso; tail attaches to root. Idle,
personality, attack, inline legacy fallback and inherited shared ash timeline
remain unchanged.

The prior local alpha audit found no direct parent-child overlap within 30
pixels of head, hair, scarf and arm pivots. Pivots may lie away from seams and
seam overlays were not measured; this neither proves gaps nor continuity. No
artwork or rig repair was made. Review both facings, hair, neck, scarf, arms,
hips and tail on PC; small rotations do not repair art.

## Effects and limitations
Existing hurt-reactive glow and scattering wisps remain. A brief hurt-only
starlight ripple appears behind Aether, centered from master size rather than
the actual hit point; it may be obscured. Effects are cosmetic and deal no
damage. Rapid consecutive hits may not restart hurt and need PC testing.

Static checks cover separation, timing, hierarchy, effect scope, preserved
clips and shared ash timeline, not engine behavior or visual quality. No Godot,
headless engine or screenshots were run. On PC review both facings, joints,
effect placement, repeated hits, interruption, return to idle, shared ash
defeat and revival.
