# Prism: Spectrum Fracture (PL3) — plan

Status: **built, unverified in Godot**. Approved as "native + shader + GDScript" and built
in one pass. The sandbox cannot run Godot, so the PC visual test is still needed. See
"Implemented (PL3)" at the end.

## Current state (traced, not guessed)
- Mutant `Prism`, only attack: `Assets/Mutants/Prism/Animations/attack_prism.json`,
  `vfx_style: prism_spectrum_fracture`, delivery `ranged`.
- Clip: 56 frames at 24 fps (2.33 s). Release 17 (0.71 s), contact 28 (1.17 s),
  sustain end 33, socket `torso`, tip `[40, -15]`.
- Composer path runs (no `CombatVFXReplacements` entry for Prism). The composer draws
  a charge, a beam with five strands, shards on the beam, a floor ring after release,
  and an impact flare with rings.
- Library layers also draw for Prism: projectile style 8, impact style 8, area style 8
  (`CombatProjectileMapping`, `CombatImpactMapping`, `CombatAreaMapping`). They stack
  under the composer. A rebuild must gate them off, the same way native attacks do.
- No native C/C++ module exists for Prism. Repo rule: each attack owns native source.

## Sequence (all from one clock, 56 frames)
- **Anticipation 0–17:** spectral motes converge on the torso socket. A faceted
  crystal shard orbits the torso. The core cycles through the spectrum. Caustic light
  falls on the floor beneath the Prism.
- **Delivery 17–28:** the beam leaves the socket as a white core. It splits into five
  dispersion bands along the path, each wobbling with secondary motion. Prismatic
  shards ride the beam front. Light shafts fan out from the core.
- **Contact 28:** a refracted cross-flare, three offset chromatic rings, spectrum
  shards thrown off the target, and a colored environment-light pulse at the target.
- **Dissipation 28–56:** caustic lines on the floor fade over about 1.4 s. Motes drift
  up and fade. Crystal shards settle and dissolve. Light falls back to rest by frame 56.

## "Terraria RTX" look (what it means here)
- Dynamic light: colored light sources that tint the battlefield through the existing
  `environment_light` path (`CombatVisualController`), with soft falloff, not flat glow.
- Additive layered glow with bloom-like halos and light shafts, kept bounded.
- Refraction: dispersion bands with per-band offset, plus a shader for the caustic
  floor and beam glow.
- No copied third-party art or code. Terraria screenshots are inspiration only.

## Implementation plan (if approved)
- **Native C (`prism_spectrum_fracture.c/.h`):** deterministic beam dispersion and
  shard trajectories. Bounded counts, no allocations per frame.
- **Native node + bindings:** `NemsisPrismSpectrumFracture` with `sample_*` methods.
  Added to the campaign FX extension and to its probe.
- **Shader (`PrismSpectrumFracture.gdshader`):** beam glow, dispersion, caustic floor.
- **GDScript (`PrismSpectrumFractureVFX.gd`):** connects the clock, socket and contact;
  gates off the library layers for Prism; emits environment light.
- **Gates:** `AttackVFX.gd` native gate for Prism, following the Sovereign Drive pattern.
- **Tests:** C test under ASan/UBSan; link test; GDScript smoke test.
- **Doc:** this file, updated with the build steps and a PC test checklist.

## Scope and budget
- Project rule: at least 2,000 lines of attack-specific source for a rebuilt attack,
  counted as logic separately from data, comments, generated tables and tests.
- Crownfall fell short of this budget. Report that honestly on the next pass.

## Needs from you
- **Native rebuild on your PC.** Same SCons command as PL2. The game fails visibly
  until the library is rebuilt.
- **Not verified here.** Godot isn't run in this sandbox. Appearance, timing, mobile
  cost, and the environment light need your PC test.

## Implemented (PL3)
- Native: `Native/CampaignFX/src/prism_spectrum_fracture.{h,c}` (twelve samplers, pure functions
  of the authored frame), `prism_spectrum_fracture_node.{h,cpp}` (`NemsisPrismSpectrumFracture`),
  registered in `register_types.cpp`.
- Shader: `Assets/VFX/Shaders/PrismSpectrumFracture.gdshader` (additive, unshaded beam field).
- GDScript: `Scripts/Mutants/PrismSpectrumFractureVFX.gd` (wrapper, colored light commands).
  Wired in `AttackVFX.gd` through `_is_native_prism_fracture`, `_configure_prism_fracture`,
  and `_sample_prism_fracture`. The library and composer layers are skipped for `attack_prism`.
- Probe: `NativeGameRequirement.gd` checks the Prism class and its twelve methods.
- Old path removed from `AttackVFXComposer.gd` (Prism charge, beam, shards, floor, impact).
- Mappings: `CombatAreaMapping`, `CombatProjectileMapping`, `CombatImpactMapping` return -1 for
  Prism, with a restore comment.
- Smoke test: `Scripts/tests/test_native_prism_spectrum_fracture.gd` (run on PC).
- Restore point: `Backups/Prism_PreNative/` (the pre-PL3 files, from `main` at 36c48d7).
  Those files are reference copies only.

### Not done or unverified
- The SConstruct build against godot-cpp 4.4 (the link was not checked in this sandbox).
- Godot load of the shader and the wrapper, and a visual check of the look.
- Frame cost on mobile (`_mobile` halves the particle counts).
- Environment light strength and falloff in battle.
- The Sovereign's `prismatic_cleave` (`attack_prism` on `CrystallineSovereign`) is unchanged.

## Canvas-free rebuild (presentation change, Prism sheet only)

Requested: remove the canvas look for every mutant attack except Terra.

- `Scripts/Mutants/PrismSpectrumFractureVFX.gd` has no `draw_*` call left. Lines (bands, the core, rings, caustic) are one stretched glow per segment between consecutive points, so they read as continuous strokes. Motes, the burst, riders and flares are pooled glow sprites.
- Each crystal facet is a soft glow at its centre, sized from its vertices, with three edge streaks. The bright edge still runs from the second vertex to the third.
- Each shaft is a streak from the contact point along its direction.
- The beam shader field, timing, native samples, contact glow and light commands are unchanged.
- The old wrapper is backed up to `Backups/Prism_PreCanvas/PrismSpectrumFractureVFX.gd.txt`.
- Not run in Godot. Check whether the crystal reads as a faceted shard rather than a soft smear, and whether the shafts are too faint against bright backgrounds.
