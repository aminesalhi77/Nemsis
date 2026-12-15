# Umbra — Abyssal Maw (Umbra ranged attack)

## Intent and reference
Umbra gathers darkness at its chest and sends a maw-shaped surge toward the
opponent while staying at home. The MGG animation skill was reread. Inspected
viewer source illustrates nested poses, transport and timed effects, but
comparable Umbra attack playback was not observed. Motion and procedural VFX
are original. No MGG or MyCreativeFX assets were used; MyCreativeFX game
redistribution terms remain unverified.

## Motion and combat
The dedicated `Animations/attack_umbra.json` is 56 frames at 24 fps. Frames
0–16 gather, release occurs at 17, the surge reaches the target and the
director sends one contact at 28, sustain ends at 33 and remaining frames
settle. Ranged delivery keeps the actor at home. Root, torso, shoulders and
legs remain fixed locally; head, arms, cape and tail counter. Idle,
personality, hurt, inline legacy fallback, HUD/camera and shared ash timeline
remain unchanged.

The sampled torso socket `[55,-100]` is an estimate, not a verified chest
emitter. Attacker feet are an estimated floor anchor; ranged targets are
torso-height rather than defender floor. A prior alpha audit found no direct
parent-child overlap near head, shoulder, arm, fist and cape pivots. Pivots may
be away from seams and overlays were not measured; this neither proves gaps
nor continuity. No artwork or rig repair was made. Review both facings, neck,
shoulders, arms, wrists, cape, hips, tail and emitter on PC; repair if needed.

## Effects and verification
Existing Umbra charge, surge and target impact remain. A violet release ring
appears at the attacker feet anchor, while jaw-like arcs and motes follow the
advancing surge endpoint. The arcs are VFX, not an articulated mouth. New VFX
require Umbra identity and `umbra_abyssal_maw` style, leaving legacy fallback
unchanged. Effects are cosmetic and do not deal damage. The endpoint is sampled
interpolation, not a simulated projectile or defender-floor effect.

Static checks cover separation, preserved clips, scoped VFX, timing, hierarchy
and ranged/single-contact contracts, not runtime or visuals. No Godot,
headless engine or screenshots were run. PC review should include both facings,
seams, socket, floor, surge direction and contact, HUD/zoom, interruptions,
return to idle, shared ash defeat and revival.

## PL9 native rebuild (supersedes the presentation notes above)

Status: **built, unverified in Godot**. The sandbox cannot run Godot, so the PC visual test is still needed. The motion record above still applies. The presentation notes above that describe the composer's charge, maw floor, surge, front and impact are superseded by the native rebuild. The old presentation is kept in `Backups/Umbra_PreNative/`.

### Why Umbra
- `Assets/Mutants/Umbra/Animations/attack_umbra.json`: label "Abyssal Maw", ranged, `vfx_style: umbra_abyssal_maw`, socket `torso`, tip `[55, -100]`, 56 frames at 24 fps, release 17, impact 28, sustain_end 33.
- `umbra_abyssal_maw` appears only in this file. The Umbra sheet has no other attack motion (its `animation_files` are idle, flex, attack_umbra and hurt), so the gate needs no legacy path.
- `attack_umbra` is shared with CrystallineSovereign, EmberSerpent, AbyssalDiver, Gravebound and SkeletonKing, which already have their own native or gene-level code. The gate is `sheet_prefix == "Umbra"`, `motion == "attack_umbra"`, and `vfx_style == "umbra_abyssal_maw"`.

### Sequence (one clock, 56 frames)
- Gather 3–17: violet arcs turn around the mouth and tighten. Motes orbit and stream in. The mouth light builds. The charge stops at release, as the composer did.
- Release 17: a floor halo opens under the feet and fades over 0.8 s. The surge leaves the mouth.
- Travel 17–28: the surge runs from the mouth to the target. Two strands wave along it, and two jaw arcs and fourteen diamond motes sit at the head.
- Contact 28: impact arcs open and rays fly out, fading over 0.85 s. The contact flash lights.
- Hold and tail: the surge holds until sustain_end (33), then fades over 0.18 s. It is gone by about frame 37.

### Rebuild
- Native: `Native/CampaignFX/src/umbra_abyssal_maw.{h,c}`, with 9 pure samplers: charge, motes, floor, surge, jaws, maw_motes, impact_arcs, rays and lights. Binding `umbra_abyssal_maw_node.{h,cpp}`, registered as `NemsisUmbraAbyssalMaw` in `register_types.cpp`. Each sampler takes the authored clock (frame, fps, release, impact, sustain_end, end) plus the surge distance.
- Coordinate spaces: mouth space (origin at the torso socket, +x toward the target), feet space (floor only) and contact space (target only, unrotated because the arcs and rays are radial). The wrapper rotates mouth space to the attack direction.
- Shader: `Assets/VFX/Shaders/UmbraAbyssalMaw.gdshader`. A dark violet smoky band from the mouth to the surge head, with a lilac edge and rolling waves. It uses a mix blend, so it reads as smoke, not light.
- GDScript: `Scripts/Mutants/UmbraAbyssalMawVFX.gd`.
- Gate: `AttackVFX.gd` sets `_is_native_umbra_abyssal_maw` after the motion spec is read. The composer, library projectile, area and impact layers are all skipped for that motion only.
- Composer: removed the identity-scoped Umbra flag, charge, maw floor, surge, front and impact (`_umbra_charge`, `_umbra_maw_floor`, `_umbra_surge`, `_umbra_maw_front`, `_umbra_impact`) and their calls. The Umbra sheet has no other attack motion, so they could no longer run. Gene-level Umbra code for the other sheets stays.
- Guards: `CombatProjectileMapping` (identity Umbra, returns -1), `CombatAreaMapping` (identity Umbra, returns -1) and `CombatImpactMapping` (`vfx_style` guard). The gene-level `"Umbra": 6` impact stays for the other sheets, and the Gravebound Umbra return 9 is unchanged.
- Probe: `NativeGameRequirement` checks the class and the 9 methods. It is only called from tests.

### Backups
- `Backups/Umbra_PreNative/`: nine `.txt` snapshots from `git show HEAD:` and a README.

### Tests
- C: `Native/CampaignFX/tests/test_umbra_abyssal_maw.c`. Rejected input, the windows (gather, release, travel, contact, hold, tail, clip end), bounds across the clip, and determinism. Built with ASan and UBSan, and passed.
- C++ link test: `tests/test_umbra_abyssal_maw_link.cpp`, passed.
- Godot smoke test: `Scripts/tests/test_native_umbra_abyssal_maw.gd` (not run here).
- Updated: `test_combat_projectile_library.gd` (Umbra case removed, guard check added) and `test_combat_contact_library.gd` (Umbra LibraryArea case removed, guard check added).

### Source budget
- Attack-specific source (`umbra_abyssal_maw.h`, `.c`, `_node.h`, `_node.cpp`, `UmbraAbyssalMawVFX.gd`, `UmbraAbyssalMaw.gdshader`): **960 raw lines, 783 non-blank non-comment lines, about 728 logic lines**. Under the 2,000-line repo rule. Reported, not padded.

### Checks run
- C compile with `-Wall -Wextra -Werror`. C test under ASan and UBSan. C++ link test. Node syntax check.
- Full SCons debug build for linux in `Native/CampaignFX`. Exit 0, no warnings. `strings` shows the class and all 9 sampler names.
- `gdparse` on every changed `.gd` file. `git diff --check` clean.
- Not run: Godot. The smoke tests need a PC run.

### Known limits
- The surge smoke is a shader band, not individual smoke puffs, so the texture reads differently from the old smoke stamps. This is a deliberate trade for a single native band.
- The charge stops at release, as before. The floor and the surge carry the look after release.

### Unverified until the PC test
- Look and colour of the violet smoke band, its width at fight scale, timing against the 56-frame clip, the torso socket position, the floor placement under the feet, contact placement, environment light strength, shader compile, and mobile cost.

## Demon sigil, no canvas draw calls (presentation change, Umbra sheet only)

Requested: drop the canvas look for Umbra and give the attack a devil feel.

- `Scripts/Mutants/UmbraAbyssalMawVFX.gd` no longer uses any `draw_*` call. Every layer (floor rings, charge arcs, motes, surge strands, jaws, maw motes, impact arcs, rays) is a pooled `Sprite2D` sharing one soft glow texture and one additive material. The native samples place them each frame, so the clock still sets everything and scrubbing is stable.
- New devil sigil over the mouth, in an unrotated root so it faces the viewer:
  - A pentagram (five edges, each vertex linked to the one two steps round) and a circle ring.
  - Both build from frame 3 to release, spin slowly, and flicker.
  - Two red eyes dim while it builds and flare at release.
  - The sigil fades over 0.25 s after release.
- Palette: crimson and blood-red particles and arcs, with red-orange contact arcs. The surge shader (`UmbraAbyssalMaw.gdshader`) changes from violet to a near-black core with a blood-red edge. Lights use the same red hues.
- Timing unchanged: the native samplers and the clip (release 17, impact 28, sustain_end 33) are not touched.
- Backups: `Backups/Umbra_PreDevil/` (old wrapper and shader, from `HEAD`).
- Not run in Godot. Shader not compiled offline. Check the sigil size at fight scale and whether the sprite stacks look smooth.
