# Prism — Spectrum Fracture (Prism)

## Intent and reference
The small rainbow-crystal creature stays planted and fires a refracted beam
from its chest toward the opponent. It is distinct from Crystalline Sovereign.
The MGG animation skill was reread. Inspected viewer source illustrates nested
poses, transport and timed effects, but comparable Prism attack playback was
not observed. Motion and procedural effects are original. No MGG or
MyCreativeFX assets were used; MyCreativeFX redistribution terms remain
unverified.

## Motion and combat integration
The dedicated `Animations/attack_prism.json` is 56 frames at 24 fps. Frames
0–16 gather; release is 17; the beam reaches its target and the director emits
one contact at 28; sustain ends at 33; remaining frames settle. Ranged movement
keeps the actor at home. Root, torso and legs stay fixed locally; head, arms and
tail rotate modestly. Idle, personality, hurt, inline legacy fallback,
HUD/camera and inherited shared ash defeat are unchanged.

The sampled torso socket `[40,-15]` is an estimate, not a verified chest
emitter. The attacker feet anchor is not a verified floor point; ranged targets
are torso-height rather than defender ground. A prior local alpha audit found no
direct parent-child overlap near head, shoulder and arm pivots. Pivots may lie
away from seams and overlays were not measured; this neither proves gaps nor
continuity. Torso, hips and tail are separate root children. No artwork or rig
repair was made. Review both facings, neck, arms, waist, tail and emitter on PC.

## Effects and testing
Existing prism charge, beam and target impact remain. A rainbow ring appears at
the attacker feet anchor at release, while colored shards follow the advancing
beam endpoint. New VFX require Prism identity and `prism_spectrum_fracture`
style, leaving the legacy fallback unchanged. Effects are cosmetic and do not
deal damage. The endpoint follows moving socket-to-target interpolation, not a
separately simulated projectile or a defender-floor point.

Static checks cover separation, preserved clips, scoped VFX, timing, hierarchy
and ranged/single-contact contracts, not engine behavior or visuals. No Godot,
headless engine or screenshots were run. PC review must include both facings,
effect direction and alignment, seams, HUD/zoom, damage timing, interruptions,
return to idle, shared ash defeat and revival.
