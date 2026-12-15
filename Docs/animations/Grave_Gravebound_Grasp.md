# Gravebound — Gravebound Grasp (Umbra)

## Intent and reference
The root-covered grave creature stays planted and sends a spectral grasp from
its claw toward the opponent. The MGG animation skill was reread. Inspected
viewer source illustrates nested poses, transport and timed effects, but
comparable Gravebound attack playback was not observed. Motion and procedural
effects are original. No MGG or MyCreativeFX assets were used; MyCreativeFX
redistribution terms remain unverified.

## Motion and combat integration
The dedicated `Animations/attack_umbra.json` is 60 frames at 24 fps. Frames
0–17 gather; release is 18; the stream reaches its target and the director
emits one contact at 30; sustain ends at 34; remaining frames settle. Ranged
movement keeps the actor at home. Root, torso, legs and shoulders remain fixed
locally; the claw follows its arm and the gravestone stays on its shoulder.
Head and tail follow. Idle, personality, Terra attack, inline legacy fallback,
HUD/camera and inherited shared ash defeat are unchanged.

The sampled claw socket `[50,15]` is an estimate and moves during follow-through.
The attacker feet anchor is not a verified floor point; ranged targets are
torso-height, not defender ground. The prior local alpha audit found no direct
parent-child overlap near head, shoulder, slab, arm and claw pivots. Pivots may
lie away from actual seams and overlays were not measured; this neither proves
gaps nor continuity. No art or rig repair was made. Review both facings, neck,
shoulders, slab, claw, tail and effect alignment on PC.

## Effects and testing
Existing grave charge, shadow surge, spectral talons and target impact remain.
A broken violet ring appears at the attacker feet anchor at release, while
grave motes follow the advancing surge endpoint. New effects require Gravebound
identity and `gravebound_grasp` style, leaving the legacy Umbra fallback
unchanged. They are cosmetic and do not deal damage. The endpoint follows the
moving claw-to-target interpolation, not a separately simulated projectile or a
defender-floor point.

Static checks cover separation, preserved clips, scoped VFX, timing, hierarchy
and ranged/single-contact contracts, not engine behavior or visuals. No Godot,
headless engine or screenshots were run. PC review must include both facings,
effect direction and alignment, seams, HUD/zoom, damage timing, interruption,
return to idle, shared ash defeat and revival.

## Canvas-free spectral hand (presentation change, Gravebound Grasp)

Requested: no canvas look for any mutant attack except Terra. This was the canvas part of the Gravebound Grasp attack. The wrapper, shader, and native samples are unchanged.

- `Scripts/Mutants/GraveboundGraspHand.gd` has no `draw_*` call. Each finger segment is three pooled `Sprite2D` glows stretched along the segment: a dark outline and a translucent spectral body (normal blend), and a narrow additive glint.
- Each knuckle is one additive glow disc at the joint where the old circle was drawn.
- Glow diameters are scaled by 2 (`GLOW_VISIBLE_RATIO`), because a soft radial glow's visible stroke is about half its diameter. This keeps the old stroke widths.
- Mobile still skips finger 1.
- Every sprite is set or hidden each frame, so a skipped finger or faded segment never keeps a stale pose.
- The old helper is backed up to `Backups/GraveboundGrasp_PreCanvas/GraveboundGraspHand.gd.txt`.
- Not run in Godot. Check the hand's silhouette and glint on PC and mobile.
