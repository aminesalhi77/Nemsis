# Terra: Faultline Slam (PL4) — plan

Status: **built, unverified in Godot**. Option B approved. Built in one pass: native,
shader and GDScript. The sandbox cannot run Godot, so the PC visual test is still needed.
See "Implemented (PL4)" at the end.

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

## Implemented (PL4)
- Native: `Native/CampaignFX/src/terra_faultline_slam.{h,c}` (seven pure samplers on one clock:
  fissures, ridge, chunks, teeth, dust, shock, lights), `terra_faultline_slam_node.{h,cpp}`
  (`NemsisTerraFaultlineSlam`), registered in `register_types.cpp`.
- Shader: `Assets/VFX/Shaders/TerraFaultlineSlam.gdshader` (additive warm ground glow behind
  the front).
- GDScript: `Scripts/Mutants/TerraFaultlineSlamVFX.gd` (wave node mirrored, never rotated, so
  "up" stays up; warm light commands). Wired in `AttackVFX.gd` through
  `_is_native_terra_faultline_slam`, `_configure_terra_faultline` and `_sample_terra_faultline`.
  The library and composer paths are skipped for `attack_terra` on Terra.
- Removed: `"Terra:attack_terra"` from `CombatVFXReplacements.gd`. The composer's
  `_terra_faultline`, `_terra_slam_teeth` and `_terra_impact` and their call sites.
- Mappings: `CombatAreaMapping` returns -1 for `terra_faultline_slam`. `CombatImpactMapping`
  has a guard on `vfx_style == "terra_faultline_slam"`. The gene-level Terra mapping stays
  at 4 for Crownfall, Gravebound, Cheester and the Serpent.
- Probe: `NativeGameRequirement.gd` checks the Terra class and its seven methods.
- Smoke test: `Scripts/tests/test_native_terra_faultline_slam.gd` (run on PC).
- Restore reference: `Backups/Terra_PreNative/`.

### Checks run (offline)
- C test under ASan and UBSan: passes. Link test: passes.
- `-Werror` compile of the C source: passes.
- Node syntax check: passes.
- Full native library build with SCons (godot-cpp, debug, linux): builds and links. The
  class name and method names are present in the `.so`.
- `gdparse` on every changed `.gd`: passes.

### Budget (honest)
- Attack-specific source: 913 raw lines, about 710 code lines (header, C, node, wrapper, shader).
  Short of the 2,000-line rule. The gap is reported, not padded.

### Not verified
- Godot load of the shader and the wrapper, the look, timing, environment light strength,
  mobile cost, and how the ridge reads at fight scale.
- The wave is horizontal from home to the target's x. A target far above or below the Terra
  is not modelled.
- `Terra` composer colour helpers still read `_terra` (kept, not dead code, for Terra's colour).

## Jump, landing and vibration (clip change, Terra sheet only)

Requested: the slam should feel heavier. Terra now jumps, then drops onto the ground at contact, then rumbles.

Clip change in `Assets/Mutants/Terra/Animations/attack_terra.json` only. The other sheets that use `attack_terra` have their own files and are unchanged.
- Timing is unchanged: frames 52, 24 fps, release 15, impact 24, sustain_end 27. The contact frame is still the frame the fist meets the ground.
- A `root` channel is added at every pose, since a missing channel reads as rest. Moves are in rig units (about 0.22 screen px per unit at the standard fight scale).
  - Crouch at 5 (down 20, squash 1.03/0.94), takeoff at 10 (up 120, stretch 0.98/1.04).
  - Apex at 15, the release frame, at up 300. Fall through 18 (250) and 21 (130).
  - Land at 24, the impact frame: ground, squash 1.08/0.90.
  - Vibration 25 to 31, a decaying shake of about ±12 units, then rest at 32.
- Limb keys (arm_r, fist_r, head, tail) at the new frames 25, 26, 28 to 32 are interpolated from the existing keys, so limb motion is unchanged. Maximum drift over the clip is about 0.0001 degrees (rounding).
- The screen shake that already runs on every hit at impact (`CombatScene` light shake) is not changed.
- Backup of the previous clip: `Backups/Terra_PreJump/attack_terra.json.txt`.

Unverified until the PC test: whether the jump height reads well at fight scale, whether the landing squash looks right, whether the vibration is strong enough, and the feel of the fall timing.

## Heavier landing shake (code change, Terra attacker only)

- `CombatVisualController.play_attack_sequence` now wraps the contact callback when the attacker is Terra and the motion is `attack_terra`. At contact it emits `heavy_impact_requested(11.0, 0.3)`, which `CombatScene` connects to its existing `screen_shake`. The shake is 2× the light hit shake (5.5). The `screen_shake` call takes the larger value, so the normal hit shake still runs.
- Gated on the Terra sheet, so other sheets that share `attack_terra` are unchanged. The defender side is not affected.
- Backups: `Backups/Terra_PreLanding/` (`CombatVisualController.gd.txt`, `CombatScene.gd.txt`).
- Not run in Godot. The `screen_shake` setting still turns the shake off in Settings.
