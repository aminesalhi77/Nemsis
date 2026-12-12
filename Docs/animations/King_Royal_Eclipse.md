# Skeleton King — Royal Eclipse (Umbra)

## Intent and reference
The armored monarch casts a violet eclipse from his staff without advancing;
his free arm commands while his head and cape follow. The MGG animation skill
was reread. Viewer source illustrates nested transforms, transport and separate
timed effects, but no comparable king attack playback was observed. Motion and
procedural effects are original. No MGG or MyCreativeFX assets were used;
MyCreativeFX game redistribution terms remain unverified.

## Motion and integration
The dedicated `Animations/attack_umbra.json` runs 60 frames at 24 fps. Frames
0–17 prepare, release is 18, contact is 30, sustain ends at 34, and the
remaining frames settle. Existing ranged movement stays at home and the director
emits one contact. Root, torso, legs, staff-side arm, hand and staff remain at
rest locally; the crown follows the head and the free hand follows the arm.
Other clips, the inline legacy Umbra fallback, camera/HUD and shared ash defeat
remain unchanged.

The staff-tip socket `[-55,-230]` is an estimate; the stream samples its
current position during follow-through. The actor feet anchor is not a verified
floor point, and ranged target is torso-height, not defender ground. The prior
local alpha audit found no direct parent-child overlap near several head,
shoulder, arm, hand, staff and cape pivots. Pivots may be offset from the seam
and seam overlays were not measured; this neither proves separation nor
continuity. Small rotations do not repair artwork. Review both facings, grip,
neck, free arm, crown, cape, staff tip and floor placement on PC.

## Effects and testing
Existing king charge, eclipse stream and target impact remain. A broken violet
seal expands at the attacker feet anchor at release, while curved fragments
follow the stream's advancing endpoint. New effects require both Skeleton King
identity and this clip's `king_royal_eclipse` style, leaving the fallback
unchanged. They are cosmetic and do not deal damage.

Static checks cover separation, prior clips, scope, timings, parentage and
ranged/contact contracts, not engine behavior or visuals. No Godot, headless
engine or screenshots were run. PC review must include both facings, spell
alignment and direction, floor, damage timing, HUD/zoom, interruptions, return to
idle, shared ash defeat and revival.
