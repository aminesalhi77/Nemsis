# Pyro — Fire Snack (personality)

## Intent and reference
Pyro notices its floating hand-flame, brings it toward its mouth, appears to
swallow, flares, then reforms it. This is a personality action, not an attack.
The MGG skill was reread. Comparable named MGG creature personality playback
was not observed; the viewer's nested transforms and separately timed effects
informed the architecture, not a copied performance. Motion and procedural
VFX are original. No MGG or MyCreativeFX assets were used; MyCreativeFX game
redistribution terms remain unverified.

## Motion, rig and timing
`Animations/flex.json` is a separate non-looping 108-frame clip at 24 fps.
Frames 0–24: notice and lift; 24–44: open jaw and draw orb inward while it
shrinks; 44–65: hold swallowed and flare; 65–96: re-form near hand; 96–108:
settle. Root, torso and legs stay fixed locally; head, jaw, arms and tail move
modestly. The orb is intentionally independent and follows arm_r; the jaw
follows the head, and their alignment is not guaranteed. This is a 2D cutout
illusion, not a physically simulated swallow. Existing interpolated pose and
brief auto-flex scheduling remain. Idle, attacks, hurt, legacy fallback and
inherited shared ash timeline are preserved.

The rest-pose alpha audit found no direct overlap within 30 pixels of head,
arm, orb and jaw pivots. Pivots may lie away from seams and seam overlays were
not measured; this neither proves gaps nor continuity. The orb is intentionally
separate. No artwork or rig repair was made. PC review must check both facings,
neck, shoulders, jaw and mouth interior, arm/orb path, tail, grounding,
interruption/recovery and automatic return to idle.

## Effects and defeat
Existing body/eye flare and embers support the swallow. A flex-only sampled
ember halo appears behind the figure during the flare, at an estimated body
center, with no gameplay effect. Its placement, intensity and readability need
PC review. Legacy Pyro-only defeat cooling is disabled and Pyro embers are
suppressed during defeat, leaving the inherited shared ash effect; the common
cooling variable used by other mutants is unchanged. Shader appearance,
shared ash and revival have not been tested in engine.

Static checks and syntax parsing do not establish runtime behavior, physical
continuity or visual quality. Godot, headless engine and screenshots were not
run, per user instruction.
