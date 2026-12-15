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
- Layers: gather motes, a charge ring, gather arcs, energy beads, a ground rune sigil at the staff, pre-charge pulse rings, helical filaments, heat shimmer strands along the lance, the lance ribbon, lance afterimages, flares, a whip tail after withdrawal, an afterglow comet trail, shed sparks and spark streaks, contact shards, contact rays, a main shockwave, a slower aftershock ring, contact debris, cracks, a ground scorch, glints, a wind wake, curved ember returns and ember trails, footfall kickup, residue, contact dust, dust streaks, judder recoil on the staff, and two home rings.
- Mobile: `_budget` halves the particle counts. Distances above 3000 px are rejected in GDScript, and the unit is raised when `distance / unit` would pass the native cap of 4900, so long drives draw instead of hiding.
- Startup: `_configure_king_sovereign_drive` checks the bool from `initialize()` and drops the node if the native library is missing a method.
- Native: `Native/CampaignFX/src/king_sovereign_drive.{h,c}` and `king_sovereign_drive_node.{h,cpp}`, registered as `NemsisKingSovereignDrive`. Startup probe in `Scripts/World/NativeGameRequirement.gd`.
- Presentation: `Scripts/Mutants/KingSovereignDriveVFX.gd` and `Assets/VFX/Shaders/KingSovereignDrive.gdshader`, mounted at `SmokeAndMaterials/KingSovereignDrive`.

Offline checks (no Godot run): the native C test builds with `-Werror -Wpedantic` and passes under `-fsanitize=address,undefined`. The C++ link test compiles and exits 0; it prints nothing on success. Node binding passes `-fsyntax-only`. SCons debug and release build with no warnings and both load with `os.RTLD_NOW`. `gdparse` passes on every changed GDScript file. The probe's method list matches the 35 bound `sample_*` methods. Shader braces and parentheses balance. `git diff --check` is clean.

Line count (strict, excluding comments, blanks and lone delimiters): 1,998 meaningful lines in the dedicated PL2 native header, implementation, node binding, shader and GDScript files, and 2,025 including the 27 sovereign-specific lines in `AttackVFX.gd`. The C test is excluded from both counts. The 2,000-line target is met; this does not change the merge decision, which waits for the PC review below.

Not verified: the 60-frame reference status after these changes has not been checked in Godot. Treat it as open until the PC review confirms it.

PC review list: the lance reads as one gold-violet line from the staff tip to contact; the lance head stays on the target's strike point while the king returns, stretching back toward the staff, and lets go just before the king is home (about frame 58-60); the rune sigil and pre-charge pulses charge during the gather and clear before the advance ends; the heat shimmer and afterimages stay on the lance axis; the judder is a short recoil at frame 30 and settles by about frame 45; contact debris and the aftershock land after the main shock and fade before the return; contact pulse lands on frame 30; the return to home matches the old timing; the ember return and dust trail stay inside the 5.0 s clip; generic Mecha streaks are gone; both facing directions look correct; a long drive (over 1000 px) still shows the lance, and the 60-frame reference matches.

## Canvas-free rebuild (presentation change, Sovereign Drive only)

Requested: remove the canvas look for every mutant attack except Terra.

- `Scripts/Mutants/KingSovereignDriveVFX.gd` has no `draw_*` call left. Every layer is a pooled `Sprite2D` on one soft glow texture, on an additive material.
- Lines (the sigil, arcs, pulses, charge ring, heat strands, the scorch, cracks, shock and aftershock rings, the home rings and the dust streaks) are one stretched glow per segment between consecutive points. Closed rings join their last point to the first.
- The lance ribbons (glow and core) and the filaments are chains of segments, with the native half-width at each end. Mobile still shows one filament strand.
- Shards, rays, wind, flares and spark streaks are streaks. Motes, residue, afterglow, beads, glints, sparks, shed, trails, embers, debris, contact dust, kickup and dust points are glow particles. Mobile still halves the scatter layers.
- The gather glow is two discs at the staff. Echoes are glow discs with the old 2.2× size.
- The lance field, seal shaders, judder, timing, native samples and palette are unchanged.
- Every pooled sprite is set or hidden each frame, so a budgeted or hidden sprite never keeps a stale position.
- The old wrapper is backed up to `Backups/KingSovereignDrive_PreCanvas/KingSovereignDriveVFX.gd.txt`.
- Not run in Godot. This is the largest rebuild of the series. Check the sprite count on mobile, whether the lance still reads as one continuous ribbon, and whether the burst rings read as rings.
