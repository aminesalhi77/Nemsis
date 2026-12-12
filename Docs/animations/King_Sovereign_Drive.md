# Skeleton King — Sovereign Drive (Mecha)

## Intent and reference
The armored skeletal monarch advances with his staff and delivers a powered
melee strike, then returns home. The MGG animation skill was reread. Inspected
viewer source illustrates coordinating nested poses, movement scheduling and
separate timed effects, but comparable king melee playback was not observed.
Motion and procedural effects are original; no MGG or MyCreativeFX assets were
used, and MyCreativeFX game redistribution terms remain unverified.

## Motion and integration
The separate `Animations/attack_mecha.json` is 60 frames at 24 fps. Frames
0–11 gather; the existing melee solver advances the entire actor from frames
11–30; the director emits one contact at frame 30; follow-through lasts to 39,
then the actor returns home by frame 60. Release is 18 and trail 15–34. Root,
torso and legs have no local tracks; the staff-side arm carries the child hand
and staff with no independent staff rotation. Head/crown and cape follow.
Because no footsteps are animated, the whole-character movement can slide and
is not a genuine walk. Other attacks, idle, flex, hurt, legacy fallback,
HUD/camera and shared inherited ash defeat remain unchanged.

The melee solver aligns its estimated staff-tip socket `[-55,-230]` with a
target point at the same strike height; visible weapon contact, target height,
actor spacing and floor alignment are not verified. A previous local alpha
audit found no direct parent-child overlap near several head, arm, hand, staff
and cape pivots. Pivots may be away from seams and overlays were not measured;
this neither proves gaps nor continuity. Restrained rotations do not repair
artwork. Check both facings, staff grip, neck, shoulders, hips, floor and
contact on PC; repair artwork or rig if required.

## Effects and testing
Existing Mecha streaks and impacts remain; despite generic helper names, their
socket is the staff tip, not the free fist. New gold-violet arcs follow the
sampled staff tip, and a short launch ring stays at the home presentation anchor.
The ring is not a verified foot-contact point. These effects require Skeleton
King identity and `king_sovereign_drive` clip style and do not deal damage.

Static checks cover registration, preserved clips, identity/style scoping,
movement/contact contracts and hierarchy, not engine playback or visuals.
No Godot, headless engine or screenshots were run. PC review must include both
facings, approach and sliding, staff contact, spacing, return, HUD/zoom, single
damage, interruption, shared ash defeat and revival.
