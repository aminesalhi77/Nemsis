# Aqua: Tidal Surge (PL5) — plan and record

Status: **built, unverified in Godot**. The user waived plan approval for this task
("dont wait for my approval and rebuild its attack"). The native, shader and GDScript
work was done in one pass. The sandbox cannot run Godot, so the PC visual test is still needed.

## Why Aqua
- Aqua has one attack folder: `Assets/Mutants/Aqua/Animations/attack_aqua.json`, label
  "Tidal Surge", delivery `ranged`, `vfx_style: aqua_tidal_surge`, socket `orb`, tip `[0, 0]`.
- Its look used the library projectile (style 3), the library impact (style 2), and extra
  library studies, all driven by the `Aqua:attack_aqua` replacement. The composer's Aqua
  code (`_aqua_tidal_floor`, `_aqua_tidal_crest`) never ran for the attack.
- `attack_aqua` is also used by AbyssalDiver. Its `vfx_style` is `diver_pressure_jet`, and it
  keeps the `AbyssalDiver:attack_aqua` area replacement. Its gene-level Aqua composer code
  (`_aqua_charge`, `_aqua_surge`, `_aqua_impact`, and the `_diver_*` helpers) is unchanged.

## Current clip (traced)
- 48 frames at 24 fps (2.0 s). Release frame 16 (0.67 s), contact frame 25 (1.04 s), sustain
  end 30.
- The AttackDirector reads `frames`, `fps`, `release` and `impact` straight from the authored motion. All four are present in the JSON.

## Sequence (one clock, 48 frames)
- Charge 0–16: the orb gathers charge. Partial arcs spin around it, and glow motes orbit it.
- Release 16: the torrent leaves the orb and travels toward the target at constant speed.
  Its body fills in over two frames. Foam crests ride just behind the front, and droplets
  stream back from it. Bubbles rise through the body. Floor ripples open under the Aqua's feet.
- Contact 25: a splash sprays from the impact point, and two impact rings open. The
  contact light flashes.
- Settle 25–48: the splash falls and fades, the rings close, and the torrent dissolves by the clip end.

## Look
- Cool cyan and teal. The torrent is a deep blue body with pale crests. The charge arcs
  shift from cyan to near-white.
- Warm light is not used. The Aqua light is cyan, and it passes through the same
  `environment_light` path as Prism and Terra.
- No copied third-party art or code.

## Rebuild (what was built)
- Native: `Native/CampaignFX/src/aqua_tidal_surge.{h,c}`. Eleven pure samplers: charge,
  orbit, body, crests, foam, droplets, bubbles, ripples, splash, rings and lights. Node
  binding `aqua_tidal_surge_node.{h,cpp}`, registered in `register_types.cpp`.
- Coordinate spaces: surge space (origin at the orb socket, +x toward the target),
  floor space (under the feet), contact space (at the target, unrotated).
- Shader: `Assets/VFX/Shaders/AquaTidalSurge.gdshader` (additive torrent glow with a
  moving sheen and a bright lip at the band edges).
- GDScript: `Scripts/Mutants/AquaTidalSurgeVFX.gd`. It rotates the surge space toward the
  target, so a torrent aimed high, low, or across the field reads correctly. Floor ripples
  sit under the feet, and the splash and rings sit at the contact point.
- Gate: `AttackVFX.gd` sets `_is_native_aqua_tidal_surge` only for
  `sheet_prefix == "Aqua"` and `motion == "attack_aqua"`. AbyssalDiver is unchanged.
- Removed: `"Aqua:attack_aqua"` from `CombatVFXReplacements.gd`. The composer's identity-scoped
  Aqua floor and crest branches, and their two dead functions. Gene-level Aqua branches stay.
- Guards: `CombatProjectileMapping` (Aqua `aqua_tidal_surge` returns -1),
  `CombatAreaMapping` (same), and `CombatImpactMapping` (`vfx_style` guard). These only
  match the `aqua_tidal_surge` style, which AbyssalDiver does not use.
- Probe: `NativeGameRequirement.probe()` checks the class and the 11 methods. The probe is
  only called from tests, so a missing rebuild fails silently in game, as with Prism and Terra.

## Backups
- `Backups/Aqua_PreNative/`: eight `.txt` snapshots from `git show HEAD:` and a README.

## Tests
- C: `Native/CampaignFX/tests/test_aqua_tidal_surge.c`. Rejected input, phase timing, bounds,
  determinism. Built with ASan and UBSan.
- C++ link test: `tests/test_aqua_tidal_surge_link.cpp`.
- Godot smoke test: `Scripts/tests/test_native_aqua_tidal_surge.gd` (not run here).
- Updated: `test_combat_vfx_replacements.gd` (removed stale Aqua and Terra cases, added checks
  that both now use the native sampler), `test_combat_projectile_library.gd` (removed Aqua),
  and `test_additional_attack_phases.gd` (removed the Aqua case, which expected library extras).
  That file was not "clock only" as first assumed.

## Source budget
- Attack-specific source (`aqua_tidal_surge.h`, `.c`, `_node.h`, `_node.cpp`,
  `AquaTidalSurgeVFX.gd`, `AquaTidalSurge.gdshader`): **1,104 raw lines, 880 non-blank
  non-comment lines, about 745 logic lines**. Measured by `/tmp/aqua_budget.py`.
- The repo rule asks for at least 2,000 lines. **This build is under it**, as PL3 (Prism,
  about 1,171 raw) and PL4 (Terra, 913 raw) were. It is reported, not padded.

## Checks run
- C compile with `-Wall -Wextra -Werror`.
- C test under ASan and UBSan, and the link test.
- Full SCons debug build for linux in `Native/CampaignFX` (`GODOT_CPP=vendor/godot-cpp`). It
  built with no warnings. `strings` shows the class and all 11 sampler names. `nm -D` is
  not used because the binary is stripped.
- Node syntax check with `-Wno-unused-parameter` (godot-cpp headers).
- `gdparse` on every changed `.gd` file.

## Known limits
- The torrent is a straight line from the orb to the target point. It does not curve.
- The orb sits at tip `[0, 0]` on socket `orb`. Its position in game is unverified.
- Mobile: foam and bubble counts halve on mobile, as in Terra.

## Unverified until the PC test
- Look and colour, timing against the 48-frame clip, environment light strength, shader
  compile, floor ripple placement under the feet, mobile cost, and whether the torrent reads
  as a surge at fight scale.
- Whether AbyssalDiver's `attack_aqua` behaviour is unchanged in game (its gene-level code is untouched, but this is not yet seen in game).

## Canvas-free rebuild (presentation change, Aqua sheet only)

Requested: remove the canvas look for every mutant attack except Terra.

- `Scripts/Mutants/AquaTidalSurgeVFX.gd` has no `draw_*` call left. The water body is now one stretched normal-blend glow per column, from the upper edge point to the lower edge point. The width comes from the column spacing, so neighbours overlap into a soft dark mass. Mobile keeps the same body columns.
- The crest, edge, charge, foam, droplet, bubble, orbit, ripple, impact ring and splash layers are pooled `Sprite2D` nodes on one shared glow texture. Light layers are additive. Droplets and splash are stretched streaks.
- The torrent body shader field, timing, native samples and light commands are unchanged.
- The old wrapper is backed up to `Backups/Aqua_PreCanvas/AquaTidalSurgeVFX.gd.txt`.
- The `SPRAY_SATURATION` constant was unused, so it is removed.
- Not run in Godot. Check whether the body reads as water at fight scale and whether the strand glows are too thick or too blurred.

## Stroke fix (presentation change, same sheet only)

- Strokes and rings are drawn as one stretched glow per segment between consecutive points, not one round dot per point. Dots at wide point spacing read as beads. Closed rings also join the last point to the first. Widths and alphas are unchanged. The old wrapper is in the `_PreCanvas` backup folder.
- Not run in Godot. Check that the lines look continuous at fight scale.
