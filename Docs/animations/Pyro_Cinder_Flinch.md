# Pyro — Cinder Flinch (hurt)

## Intent and reference
Pyro snaps its head and arms back immediately; tail follows and counters before
settling. The MGG animation skill was reread. Comparable named MGG creature
hurt playback was not observed. Inspected viewer source suggests nested poses
and timed effects, not a copied performance. Motion and procedural VFX are
original. No MGG or MyCreativeFX assets were used; MyCreativeFX game
redistribution terms remain unverified.

## Motion and rig
`Animations/hurt.json` is a separate non-looping 22-frame clip at 24 fps.
Frames 0–4 recoil, 4–10 follow and counter, and 10–22 settle. Root, torso and
legs remain fixed locally. Head, arms, jaw and tail rotate modestly; the
floating flame follows arm_r. Idle, personality, catalog attack, inline legacy
fallback and inherited shared ash timeline remain unchanged.

A prior rest-pose alpha audit found no direct parent-child overlap within 30
pixels of head, arm, orb and jaw pivots. Pivots may lie away from seams and
seam overlays were not measured; this proves neither gaps nor continuity. The
orb is intentionally separate. No artwork or rig repair was made, and modest
rotations cannot guarantee connected joints. Review both facings, neck,
shoulders, jaw, orb, tail and feet on PC.

## Effects and limitations
The existing flame shader and embers remain. A hurt-only cosmetic orange burst
of arcs and sparks appears behind the body, centered from master size rather
than the actual hit point; it may be obscured. It does not apply damage. Legacy
Pyro defeat cooling and embers remain suppressed in favor of shared ash.
Repeated hits may not restart hurt and need PC testing, as do interruption,
return to idle, shared ash rendering and revival.

Static guards and GDScript parsing do not establish runtime behavior, joint
continuity or visual quality. No Godot, headless engine or screenshots were run.
