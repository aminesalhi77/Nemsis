# Prism — Crystal Curiosity (personality)

## Intent and reference
The small rainbow-crystal creature notices its floating crystal and makes a
curious two-arm gesture before settling. This is a random personality action,
not an attack, and Prism is distinct from Crystalline Sovereign. The MGG
animation skill was reread. Inspected viewer source illustrates nested poses
and timed effects, but comparable Prism personality playback was not observed.
Motion and procedural effects are original. No MGG or MyCreativeFX assets were
used; MyCreativeFX game redistribution terms remain unverified.

## Motion and rig
The dedicated `Animations/flex.json` is 120 frames at 24 fps, non-looping,
and retains `personality: true`. Frames 0–30 notice and prepare; 30–75 hold and
counter; 75–120 settle. Root, torso and legs remain fixed locally; head, arms
and tail rotate modestly. Auto-flex selection is unchanged. Idle, attack,
hurt, inline legacy fallback and inherited shared ash defeat remain unchanged.

The prior local alpha audit found no direct parent-child overlap within 30
pixels of head, shoulder and arm pivots. Pivots may be offset from the actual
seams and seam overlays were not measured; this neither proves gaps nor
continuity. Torso, hips and tail are separate root children. No artwork or rig
repair was made; small rotations cannot repair art. Review both facings, neck,
shoulders, arms, waist and tail base on PC; repair if needed. Small rotations
may not read clearly at combat size.

## Effects and limitations
Existing core glints and floating personality crystal remain. The crystal
follows its existing independent master-coordinate path; its contact with the
hands and eye alignment are not verified. A flex-only rainbow halo appears
behind the figure and fades before the action ends. Its center is estimated
from master size and may be occluded. Effects are cosmetic and deal no damage.

Static checks cover separation, timings, hierarchy, state scope, preserved clips
and shared defeat, not engine behavior or visual quality. No Godot, headless
engine or screenshots were run. On PC review both facings, gesture readability,
crystal path, halo, seams, auto-flex, return to idle, shared defeat and revival.
