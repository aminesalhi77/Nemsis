# Abyssal Diver — Hadal Grasp (Umbra)

## Intent and reference
The armored diver remains at range and sends a deep-violet grasp from the large
claw toward the opponent. The MGG animation skill was reread. The inspected
viewer source demonstrates nested poses, transport and timed effects, but
comparable diver Umbra playback was not observed. Motion and procedural effects
are original; no MGG or MyCreativeFX assets were used and MyCreativeFX
redistribution terms remain unverified.

## Motion and combat integration
The dedicated `Animations/attack_umbra.json` is 60 frames at 24 fps. Frames
0–17 gather; release is 18; the stream reaches its target and the director sends
one contact at 30; sustain ends at 34; remaining frames settle. Ranged movement
stays at home. Root, torso, legs and shoulders have no local tracks; both arms
and helmet move modestly, with claws following their parent arms and no
independent claw translation. Other attacks, inline legacy fallback, HUD/camera
and inherited shared ash defeat are unchanged.

The claw socket `[50,15]` is an estimate, not a verified emitter; it moves
during follow-through. The attacker feet anchor is not a verified floor point,
and the ranged target is torso-height, not defender ground. The prior local
alpha audit found no direct parent-child overlap near head, shoulder, arm and
claw pivots. Pivots may be away from seams and seam overlays were not measured;
this neither proves gaps nor continuity. No art repair was made. Review both
facings, helmet, shoulder, arm/claw seams, emitter and floor alignment on PC.

## Effects and testing
Existing shadow stream, talons and target impact remain. A broken violet seal
appears around the attacker feet anchor at release, while curved tendrils
converge around the advancing stream end. New effects require Abyssal Diver
identity and `diver_hadal_grasp` style; they are cosmetic and do not deal
damage. The endpoint follows the current moving claw-to-target interpolation;
it is not a separately simulated projectile or a defender-floor effect.

Static checks cover separation, preserved clips, scoped effects, timing,
hierarchy and ranged/single-contact contracts, not playback or visual quality.
No Godot, headless engine or screenshots were run. PC review must include both
facings, effect direction and alignment, seams, HUD/zoom, damage timing,
interruptions, return to idle, shared ash defeat and revival.

## Dedicated native redesign — unmerged, awaiting PC review
`DiverHadalGraspVFX.gd`, its own C sampler/C++ binding and the bounded
`DiverHadalGrasp.gdshader` replace the generic layers for this exact attack.
Deep-violet and teal spectral tendrils deform as they travel from the moving
claw socket toward the existing target, with a charge, contact glow and motes.
Previous controller, composer and impact mapping are backed up in
`Backups/AbyssalDiverHadal_PreNative/`. The approved Aqua pressure-jet
replacement and other attacks are untouched. Release 18, contact 30, sustain 34,
ranged delivery and single damage event are unchanged; the effect deals none.

The claw socket remains an estimate. Native debug/release builds, eager loading,
C timing/linkage checks, GDScript parsing and static shader checks are not engine
compilation or visual tests. Check the claw attachment, both directions,
contact, VFX toggle, cancellation, 1440p appearance and device performance in
Godot on PC. One bounded pass and a reduced mobile noise path are not proof of
performance or phone compatibility. Rebuild the native library, restart Godot
and back up saves before studio testing.
