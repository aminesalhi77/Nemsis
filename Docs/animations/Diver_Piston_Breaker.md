# Abyssal Diver — Piston Breaker (Mecha)

## Intent and reference
The pressure-suited diver advances with its large claw, delivers a powered melee
impact and returns home. The MGG animation skill was reread. Inspected viewer
source illustrates nested poses, transport scheduling and separate timed effects,
but comparable diver melee playback was not observed. Motion and procedural
effects are original. No MGG or MyCreativeFX assets were used; MyCreativeFX
redistribution terms remain unverified.

## Motion and combat integration
The dedicated `Animations/attack_mecha.json` is 60 frames at 24 fps. Frames
0–11 brace; the existing melee solver advances the whole actor during 11–30;
the director emits one contact at 30; follow-through lasts to 39 and the actor
returns home by 60. Release is 18 and trail 15–34. Root, torso, legs and
shoulders have no local tracks. The large claw follows its arm with no
independent rotation or translation; helmet and opposite arm counter. There
are no walking foot tracks: whole-character movement may slide and is not a
real walk. Idle, flex, other attacks, legacy fallback, HUD/camera and shared ash
defeat are unchanged.

The melee solver aligns the estimated claw socket `[50,15]` with the target at
strike height. Actual claw contact, spacing and floor alignment are unverified.
A previous local alpha audit found no direct parent-child overlap near the head,
shoulder, arm and claw pivots; pivots can be away from the seams and overlays
were not measured, so this neither proves a gap nor continuity. No art repair
was made. Check both facings, claw/wrist, shoulders, helmet, hips and boots on
PC; repair artwork or rig if needed.

## Effects and testing
Existing Mecha streaks and impact remain. New hydraulic arcs follow the sampled
claw socket; a brief pressure ring stays at the home presentation anchor, not a
verified foot-contact point. New VFX require Abyssal Diver identity and
`diver_piston_breaker` style; they are cosmetic and do not deal damage.

Static checks cover separation, preserved clips, scoped VFX, hierarchy and
melee/contact contracts, not playback or visuals. No Godot, headless engine or
screenshots were run. On PC review both facings, approach and sliding, claw
contact, spacing, return, HUD/zoom, damage timing, interruption, shared ash
defeat and revival.
