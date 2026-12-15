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

## PL2 Sovereign Drive (`attack_mecha`), implementation status

Approved visual plan: gathered energy at the staff tip, a gold-violet lance from staff tip to contact, a contact pulse at frame 30, retract 30–39, ember return 39–60, and a dust trail.

- Clip: 120 frames at 24 fps (5.0 s). Release 18, impact 30, recover 39, travel_start 11, trail 15–34. `return_end` 60 keeps the return to home at the original timing. `MoveChoreography.position_at` uses `spec.get("return_end", frames)`, so other attacks are unchanged.
- Generic Mecha streaks, impacts, library melee study, and composer Sovereign Drive layers are suppressed for SkeletonKing `attack_mecha` only. Backups: `Backups/SovereignDrive_PrePL2/`.
- Layers: gather motes, a charge ring, gather arcs, energy beads, helical filaments, the lance ribbon, a whip tail after withdrawal, an afterglow comet trail, contact shards, contact rays, a ground scorch, curved ember returns, dust, and two home rings.
- Native: `Native/CampaignFX/src/king_sovereign_drive.{h,c}` and `king_sovereign_drive_node.{h,cpp}`, registered as `NemsisKingSovereignDrive`. Startup probe in `Scripts/World/NativeGameRequirement.gd`.
- Presentation: `Scripts/Mutants/KingSovereignDriveVFX.gd` and `Assets/VFX/Shaders/KingSovereignDrive.gdshader`, mounted at `SmokeAndMaterials/KingSovereignDrive`.

Offline checks (no Godot run; the C test runs with asserts active): `cc -std=c11 -Wall -Wextra -Werror -Wpedantic` on the native test passed. The C++ link test printed LINK_OK. SCons debug and release both built, and both load with `os.RTLD_NOW`. `gdparse` passed on the changed GDScript. Shader braces and parentheses balance. `git diff --check` is clean.

Line count (strict, excluding comments, blanks and lone delimiters): about 1,078 meaningful lines in the dedicated PL2 native, shader and GDScript files, plus about 40 lines of `AttackVFX` integration, so about 1,120 in total. The standing target is 2,000 meaningful attack-specific lines, so PL2 is still about 880 short and is not merged.

PC review list: the lance reads as one gold-violet line from the staff tip to contact; contact pulse lands on frame 30; the return to home matches the old timing; the ember return and dust trail stay inside the 5.0 s clip; generic Mecha streaks are gone; both facing directions look correct.
