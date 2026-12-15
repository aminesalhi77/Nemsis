# Mecha — Reactor Breaker (Mecha melee attack)

## Intent and reference
Mecha winds up its claw, drives toward the opponent and delivers a reactor
strike before returning home. The MGG animation skill was reread. Inspected
viewer source illustrates nested poses, transport and timed effects, but
comparable Mecha attack playback was not observed. Motion and procedural VFX
are original. No MGG or MyCreativeFX assets were used; MyCreativeFX game
redistribution terms remain unverified.

## Motion and combat
The dedicated `Animations/attack_mecha.json` is 48 frames at 24 fps. Frames
0–10 gather; travel starts at 11; release and the director's one contact occur
at 22; follow-through holds until recovery at 29; remaining frames return home
and settle. Root, torso, shoulder and legs stay fixed locally, while shared
choreography translates the whole actor to the target and back. There are no
authored footsteps, so sliding is possible. Fist follows arm and mounted gears
follow their parents. Idle, personality, hurt, inline legacy fallback,
HUD/camera and shared ash timeline remain unchanged.

The sampled `fist_r` socket `[25,25]` and actual strike contact are not visually
verified. A prior alpha audit found no direct parent-child overlap near head,
shoulder, arm, fist and gear pivots. Pivots may be away from seams and overlays
were not measured; this neither proves gaps nor continuity. No art or rig
repair was made. Review both facings, gear mounts, neck, shoulder, wrist, hips,
feet, contact and movement on PC; repair if needed.

## Effects and verification
Existing charge, fist trail and target impact remain. A cyan launch ring uses
the home anchor at travel start; hexagonal rings and fragments appear at the
target contact point. New effects require Mecha identity and
`mecha_reactor_breaker` style, leaving fallback, Diver and King unchanged.
Launch floor and target contact placement are unverified. Effects are cosmetic.

Static checks cover split registration, preserved clips, scoped timed effects,
hierarchy and melee/single-contact contracts, not runtime or visuals. No
Godot, headless engine or screenshots were run. PC review must include both
facings, seams, footsteps/sliding, strike contact, VFX, HUD/zoom, interruption,
return home, shared ash defeat and revival.

## PL8 native rebuild (supersedes the presentation notes above)

Status: **built, unverified in Godot**. The sandbox cannot run Godot, so the PC visual test is still needed. The motion record above still applies. The composer's style-gated launch ring and contact burst are replaced by the native sampler. The identity-scoped Mecha charge, drive and impact stay for the legacy motion and the other sheets. The old presentation is kept in `Backups/Mecha_PreNative/`.

### Why Mecha
- `Assets/Mutants/Mecha/Animations/attack_mecha.json`: label "Reactor Breaker", melee, `vfx_style: mecha_reactor_breaker`, 48 frames at 24 fps, socket `fist_r`, tip `[25, 25]`, travel_start 11, trail 15 to 26, impact 22, release 22.
- `attack_mecha` is shared by Cheester, AbyssalDiver, CrowReactor and SkeletonKing. The gate is `sheet_prefix == "Mecha"`, `motion == "attack_mecha"`, and `vfx_style == "mecha_reactor_breaker"`. No other sheet uses that style, and the other four keep their own styles.
- `impact` and `release` are both 22, so the native clock launches at `travel_start` (11). The native contract needs impact after release, so `release` is not used.

### Sequence (one clock, 48 frames)
- Charge 3–22: three arcs turn around the fist and tighten. Eight lightning bolts crawl and flicker.
- Travel start 11: a launch ring opens at the home point and expands over 0.7 s.
- Trail 15–26: twelve streaks run back from the fist, with drive arcs along the punch. The trail fades over 5 frames after 26.
- Contact 22: three heptagon rings, sixteen diamonds, three impact arcs and twenty sparks start from the target. They fade within 0.8 s (rings, diamonds) and 0.75 s (arcs, sparks). The contact flash lights.
- Settle: the charge fades over 6 frames after contact. Everything is gone by the clip end (48).

### Rebuild
- Native: `Native/CampaignFX/src/mecha_reactor_breaker.{h,c}`, with 10 pure samplers: charge, bolts, rings, trail, drive, contact_rings, diamonds, impact_arcs, sparks and lights. Binding `mecha_reactor_breaker_node.{h,cpp}`, registered as `NemsisMechaReactorBreaker` in `register_types.cpp`. Each sampler takes the authored clock (frame, fps, launch, trail_start, trail_end, impact, end) plus the punch distance.
- Coordinate spaces: fist space (origin at the fist socket, +x along the punch), contact space (origin at the target) and launch space (origin at the home anchor, unrotated, for the launch rings only). The wrapper rotates fist and contact space to the punch direction.
- Shader: `Assets/VFX/Shaders/MechaReactorBreaker.gdshader`. A cyan core and halo that runs from the fist to the punch head, with a fast electric flicker.
- GDScript: `Scripts/Mutants/MechaReactorBreakerVFX.gd`.
- Gate: `AttackVFX.gd` sets `_is_native_mecha_reactor_breaker` after the motion spec is read, and skips the composer, library and impact layers for that motion only.
- Composer: removed the style-gated `_mecha_breaker_launch` and `_mecha_breaker_impact` and their two calls. They could no longer run once the native gate skips the motion. `_mecha_drive`, `_mecha_impact` and the identity charge stay for Diver, SkeletonKing and the legacy `attack` motion.
- Guards: `CombatImpactMapping` (`vfx_style` guard for `mecha_reactor_breaker`) and `CombatMeleeMapping` (identity Mecha, `mecha_reactor_breaker`, returns -1). The gene-level `"Mecha": 7` impact stays for the other attacks.
- Probe: `NativeGameRequirement` checks the class and the 10 methods. It is only called from tests.

### Light roles (fix, applies to all five PL4–PL8 wrappers)
- `_valid_command` only accepts the roles `windup`, `travel` and `impact`, and the contact test treats any `impact` command before contact as an early impact. Each wrapper's `light_commands` sent every light with the caller's `impact` role, so the pre-contact charge light failed that check.
- Fix: each wrapper sets `_pre_contact` from the authored impact frame in `sample`. Lights before contact are tagged `windup`, and lights after contact keep the caller's role. This changes the tag only, not the light.
- Applied to `PyroCinderCastVFX.gd`, `AetherCelestialGaleVFX.gd`, `AquaTidalSurgeVFX.gd`, `TerraFaultlineSlamVFX.gd` and `MechaReactorBreakerVFX.gd`.

### Backups
- `Backups/Mecha_PreNative/`: eight `.txt` snapshots from `git show HEAD:` and a README.

### Tests
- C: `Native/CampaignFX/tests/test_mecha_reactor_breaker.c`. Rejected input, timing windows, the clip, bounds and determinism. Built with ASan and UBSan, and passed.
- C++ link test: `tests/test_mecha_reactor_breaker_link.cpp`, passed.
- Godot smoke test: `Scripts/tests/test_native_mecha_reactor_breaker.gd` (not run here).
- Updated: `test_combat_contact_library.gd`. The Mecha `LibraryMelee` case is removed, because the native burst owns that contact, and a guard check is added.

### Source budget
- Attack-specific source (`mecha_reactor_breaker.h`, `.c`, `_node.h`, `_node.cpp`, `MechaReactorBreakerVFX.gd`, `MechaReactorBreaker.gdshader`): **1,058 raw lines, 868 non-blank non-comment lines, about 810 logic lines**. Under the 2,000-line repo rule. Reported, not padded.

### Checks run
- C compile with `-Wall -Wextra -Werror`. C test under ASan and UBSan. C++ link test. Node syntax check.
- Full SCons debug build for linux in `Native/CampaignFX`. Exit 0, no warnings. `strings` shows the class and all 10 sampler names.
- `gdparse` on every changed `.gd` file. `git diff --check` clean.
- Not run: Godot. The smoke tests need a PC run.

### Known limits
- Lightning flicker uses a per-frame jitter from the frame index, so scrubbing is deterministic but the crawl is only as smooth as the authored 24 fps clip.
- The launch ring stays on the home anchor, as the old composer drew it, while the fist trail and drive arcs follow the punch. The ring does not track the fist.

### Unverified until the PC test
- Look and colour, timing against the 48-frame clip, the cyan shader at fight scale, the fist socket position, contact placement on the target, environment light strength, shader compile, and mobile cost.

## Canvas-free rebuild (presentation change, Mecha sheet only)

Requested: remove the canvas look for every mutant attack except Terra.

- `Scripts/Mutants/MechaReactorBreakerVFX.gd` has no `draw_*` call left. The launch ring, the cyan trail, the drive arcs, the charge coil, the crawling bolts, the heptagon contact rings, the impact arcs and the sparks are pooled `Sprite2D` nodes on one shared glow texture, on an additive material.
- Each diamond is two crossed streaks oriented along its radius. Each trail and spark is a stretched streak.
- The launch ring still stays on the home anchor, and the fist layers still follow the punch, as in PL8.
- The shock body shader field, timing, native samples and light commands are unchanged.
- The old wrapper is backed up to `Backups/Mecha_PreCanvas/MechaReactorBreakerVFX.gd.txt`.
- Not run in Godot. Check whether the heptagon contact rings still read as rings at fight scale, and whether the trail is too thick.

## Stroke fix (presentation change, same sheet only)

- Strokes and rings are drawn as one stretched glow per segment between consecutive points, not one round dot per point. Dots at wide point spacing read as beads. Closed rings also join the last point to the first. Widths and alphas are unchanged. The old wrapper is in the `_PreCanvas` backup folder.
- Not run in Godot. Check that the lines look continuous at fight scale.
