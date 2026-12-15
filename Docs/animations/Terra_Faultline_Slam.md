# Terra: Faultline Slam (PL4) — plan

Status: **planned**. Not implemented. Waiting for approval (project rule: plan first
for a mutant attack rebuild).

## Why Terra
- Terra has one attack folder: `Assets/Mutants/Terra/Animations/attack_terra.json`,
  label "Faultline Slam", delivery `ground_wave`, `vfx_style: terra_faultline_slam`.
- Its look is currently routed around the composer, the same root cause as the Crownfall
  bug (PR #159). `CombatVFXReplacements.gd` has `"Terra:attack_terra": {"projectile": 4,
  "impact": 4}`. `AttackVFX.sample()` only runs the composer when `_replacement.is_empty()`
  (line 133), so the composer's Terra code never runs for this attack:
  `_ground_wave`, `_terra_faultline`, `_terra_slam_teeth`, `_terra_impact`.
- What the player sees today: library projectile style 4 and impact style 4 only.

## Current clip (traced)
- 52 frames at 24 fps (2.17 s). Release 15 (0.63 s), contact 24 (1.0 s),
  sustain end 27, socket `fist_r`, tip `[35, 50]`.
- Other attacks that share the name `attack_terra` (Cheester, Gravebound, RiftBellower,
  WolfskinWarden, SkeletonKing, Serpent) use other sheet prefixes. The gate is on
  `sheet_prefix == "Terra"`, so none of them change.

## Sequence (all from one clock, 52 frames)
- Windup 0–15: the Terra raises a fist and the ground under the fist cracks in a
  small glow.
- Ground wave 15–24: a fault ridge travels from the Terra's feet toward the target.
  Each crack lights up behind the ridge and dims.
- Contact 24: slam. A shock ring, a dust bloom, and rock chunks thrown in ballistic arcs.
- Settle 24–52: fissure lines hold, dust drifts and fades, and the light cools to
  nothing by the clip end (frame 52).

## Look
- Warm ochre and amber light from the fault cracks, cast on the scene with the same
  dynamic environment light used by Prism (`environment_light`).
- Dark stone chunks with a warm edge. Dust that rolls and fades.
- No copied third-party art or code. Terraria screenshots are inspiration only.

## Decision needed
- **Option A (cheap):** remove the `Terra:attack_terra` replacement, so the existing
  composer Terra code runs. This is a one-line revert. Quality is untested and may not be
  an improvement.
- **Option B (recommended, the Prism pattern):** native `NemsisTerraFaultlineSlam` with
  pure samplers, a shader, and a GDScript wrapper. Gate it on `Terra:attack_terra` in
  `AttackVFX.gd`. Move the replacement and the composer Terra branches to a backup.

## Implementation plan (Option B, if approved)
- Native: `Native/CampaignFX/src/terra_faultline_slam.{h,c}` with samplers for fault
  cracks, the ground ridge, rock chunks, dust, the shock ring, debris, and light.
  Node wrapper `terra_faultline_slam_node.{h,cpp}`. Register in `register_types.cpp`.
- Shader: `Assets/VFX/Shaders/TerraFaultlineSlam.gdshader` (additive crack glow).
- GDScript: `Scripts/Mutants/TerraFaultlineSlamVFX.gd`, with a probe in
  `NativeGameRequirement.gd`. Wire it in `AttackVFX.gd` through
  `_is_native_terra_faultline_slam`, and skip the library and composer paths for this attack.
- Mappings: `CombatImpactMapping.gd` (Terra → 4) and `CombatProjectileMapping.gd` return
  -1 for this attack. Restore comments included.
- Replacement: remove `"Terra:attack_terra"` from `CombatVFXReplacements.gd`, and update
  `test_attack_vfx.gd`, `test_authored_attacks.gd`, and `test_mutant_presentations.gd`
  where they assume the replacement.
- Backup: `Backups/Terra_PreNative/` with the pre-change files (the convention used by
  `Prism_PreNative`).
- Tests: C tests (rejected input, bounds, determinism, timing) under ASan and UBSan, a
  C++ link test, and a Godot smoke test for PC.

## Scope and budget
- Project rule: at least 2,000 lines of attack-specific source for a rebuilt attack,
  counted as logic separately from data, comments, generated tables and tests.
- The Prism rebuild fell short (about 990 non-comment lines). This plan targets the
  budget from the start: more distinct layers (crack, ridge, chunks, dust, ring, debris,
  light), each with its own sampler. Count and report it honestly at the end.

## Needs from you
- Approve Option A or B. Option B is the recommended choice.
- Confirm that you want this mutant (Terra) next.

## Unverified until the PC test
- Look, timing, environment light strength, shader compile, mobile cost, and whether the
  ridge reads as a ground wave at fight scale.
