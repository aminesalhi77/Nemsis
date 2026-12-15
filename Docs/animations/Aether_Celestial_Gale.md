# Aether — Celestial Gale (Aether ranged attack)

## Intent and reference
Aether gathers light at its chest and sends a sweeping celestial gale toward the
opponent while staying at home. The MGG animation skill was reread. Inspected
viewer source illustrates nested poses, transport and timed effects, but
comparable Aether attack playback was not observed. Motion and procedural VFX
are original. No MGG or MyCreativeFX assets were used; MyCreativeFX game
redistribution terms remain unverified.

## Motion and combat
The dedicated `Animations/attack_aether.json` is 56 frames at 24 fps. Frames
0–16 gather, release occurs at 17, the gale reaches the target and the director
sends one contact at 28, sustain ends at 32 and remaining frames settle. Ranged
delivery keeps the actor at home. Root, torso and legs remain fixed locally;
head, hair, scarf, arms and tail counter. Idle, personality, hurt, inline
legacy fallback, HUD/camera and shared ash timeline remain unchanged.

The sampled torso socket `[50,-35]` is an estimate, not a verified chest
emitter. Attacker feet are an estimated floor anchor; ranged targets are
torso-height rather than defender floor. A prior alpha audit found no direct
parent-child overlap near head, hair, scarf and arm pivots. Pivots may be away
from seams and overlays were not measured; this neither proves gaps nor
continuity. No artwork or rig repair was made. Review both facings, hair, neck,
scarf, arms, hips, tail and emitter on PC; repair if needed.

## Effects and verification
Existing Aether charge, gale and target impact remain. A pale-blue release
ring appears at the attacker feet anchor, while curved arcs and stars follow
the advancing gale endpoint. New VFX require Aether identity and
`aether_celestial_gale` style, leaving the legacy fallback unchanged. Effects
are cosmetic and do not deal damage. The endpoint is sampled interpolation,
not an independently simulated projectile or a defender-floor effect.

Static checks cover separation, preserved clips, scoped VFX, timing, hierarchy
and ranged/single-contact contracts, not runtime or visuals. No Godot,
headless engine or screenshots were run. PC review should include both facings,
seams, socket, floor, gale direction and contact, HUD/zoom, interruptions,
return to idle, shared ash defeat and revival.

---

## PL7 native rebuild (supersedes the presentation notes above)

Status: **built, unverified in Godot**. The user waived plan approval for this task, and the native, shader and GDScript work was done in one pass. The motion record above still applies. The presentation notes above that describe the composer's gale, stars and release ring are superseded. The style-gated stars and floor ring were removed from the composer, and the identity-scoped charge, gale band and impact stay for the legacy fallback. The old presentation is kept in `Backups/Aether_PreNative/`. The sandbox cannot run Godot, so the PC visual test is still needed.

### Why Aether
- `Assets/Mutants/Aether/Animations/attack_aether.json`: label "Celestial Gale", ranged, `vfx_style: aether_celestial_gale`, socket `torso`, tip `[50, -35]`, 56 frames at 24 fps, release 17, impact 28, sustain_end 32.
- Only the Aether sheet uses `aether_celestial_gale`. That was checked across all `attack_*.json` files, so a style-keyed guard cannot touch another mutant.
- The Aether sheet also has a legacy inline `attack` motion with no `vfx_style`. It still runs the composer's identity-scoped Aether charge, gale band and impact. The gate therefore skips the composer only for `attack_aether`, and the legacy motion keeps its look.
- Gene-level Aether code is shared with DreadCavalier, EmberSerpent, CrystallineSovereign, WolfskinWarden and RiftBellower. None of it was removed.

### Sequence (one clock, 56 frames)
- Charge 0–17: pale arcs spin around the torso and tighten. Motes orbit the chest.
- Release 17: a launch burst of shards leaves the torso. Ribbons appear over 2 frames and sweep toward the target. Stars drift back from the head, and filaments loop along the gale. The floor halo opens under the feet.
- Contact 28: the gale holds at the target. Impact arcs sweep outward, a contact burst lifts, and the contact flash lights.
- Settle 28–56: the ribbons dissolve over the clip tail. Arcs and burst fade within 0.9 s, the floor halo closes within 0.8 s, and the light and charge are gone by the clip end.

### Look
- Pale cyan-white ribbons with a bright crest. Stars and filaments are small and white-blue. The impact arcs are pale and the contact flash is cool.
- The gale uses the same additive glow and environment-light path as Prism, Terra, Aqua and Pyro. No copied third-party art or code.

### Rebuild (what was built)
- Native: `Native/CampaignFX/src/aether_celestial_gale.{h,c}`, with 10 pure samplers: charge, motes, ribbons, stars, flares, launch, floor, arcs, burst and lights. Binding `aether_celestial_gale_node.{h,cpp}`, registered in `register_types.cpp`.
- Coordinate spaces: gale space (origin at the torso socket, +x toward the target), floor space (under the feet), and contact space (at the target, unrotated). The contact flash light is placed at the gale distance in gale space.
- Shader: `Assets/VFX/Shaders/AetherCelestialGale.gdshader`. It is a rippling band that fills from the torso to the head.
- GDScript: `Scripts/Mutants/AetherCelestialGaleVFX.gd`. Ribbons are drawn as quads across each segment's normal, so they taper with their half-width.
- Gate: `AttackVFX.gd` sets `_is_native_aether_celestial_gale` only for `sheet_prefix == "Aether"` and `motion == "attack_aether"`. The composer, library projectile, melee, area and impact layers are all skipped for that motion.
- Removed from the composer: the style-gated Aether floor and stars, and their two helper functions. Those ran only for `attack_aether`, so they could no longer run. Identity-scoped Aether code stays for the legacy `attack` motion.
- Guards: `CombatProjectileMapping` (identity Aether, `aether_celestial_gale` returns -1) and `CombatImpactMapping` (`vfx_style` guard for `aether_celestial_gale`). The gene-level `"Aether": 5` impact stays for the other sheets.
- Probe: `NativeGameRequirement` checks the class and the 10 methods. The probe is only called from tests, so a missing rebuild fails silently in game, as with the other rebuilds.

### Backups
- `Backups/Aether_PreNative/`: seven `.txt` snapshots from `git show HEAD:` and a README.

### Tests
- C: `Native/CampaignFX/tests/test_aether_celestial_gale.c`. Rejected input, stage timing, bounds across the clip, and determinism. Built with ASan and UBSan.
- C++ link test: `tests/test_aether_celestial_gale_link.cpp`.
- Godot smoke test: `Scripts/tests/test_native_aether_celestial_gale.gd` (not run here).
- Updated: `test_combat_projectile_library.gd` (removed the Aether case, which expected a library projectile, and added a check that the native gate now skips the library).

### Source budget
- Attack-specific source (`aether_celestial_gale.h`, `.c`, `_node.h`, `_node.cpp`, `AetherCelestialGaleVFX.gd`, `AetherCelestialGale.gdshader`): **1,085 raw lines, 856 non-blank non-comment lines, about 726 logic lines**.
- This is under the 2,000-line repo rule, as PL3 to PL6 were. It is reported, not padded.

### Checks run
- C compile with `-Wall -Wextra -Werror`. C test under ASan and UBSan, and the C++ link test.
- Full SCons debug build for linux in `Native/CampaignFX`. No warnings. `strings` shows the class and all 10 sampler names.
- Node syntax check with `-Wno-unused-parameter`. `gdparse` on every changed `.gd` file. `git diff --check` clean.
- Not run: Godot. The smoke tests need a PC run.

### Known limits
- Ribbons are built from one quad per segment, with that segment's normal. Joins may show faint seams where the centre line bends sharply.
- The ribbons dissolve over the whole tail (contact to clip end, frames 28–56). The authored `sustain_end` is 32, so the dissolve is longer than the authored sustain. This is deliberate, to avoid a visible cut.
- The torso charge collapses 6 frames after release. The old composer kept its charge lit through the gale. This is a visual change.
- Filaments are halved on mobile. Stars and the burst are not reduced.

### Unverified until the PC test
- Look and colour, timing against the 56-frame clip, environment light strength, shader compile, floor halo placement under the feet, the torso socket position, the ribbon joins, mobile cost, and whether the gale reads at fight scale.

## Canvas-free rebuild (presentation change, Aether sheet only)

Requested: remove the canvas look for every mutant attack except Terra.

- `Scripts/Mutants/AetherCelestialGaleVFX.gd` has no `draw_*` call left. Each ribbon is a chain of stretched glow segments. The width tapers with the native half-width at each end, and a thin crest strand rides its centre. Each four-point star is two crossed streaks that spin with the clock.
- Flares, motes, launch streaks, the coil, the floor halo, impact arcs and the burst are pooled `Sprite2D` nodes on one shared glow texture. All are additive, since every gale layer is a light. Mobile still halves the flares.
- The gale body shader field, timing, native samples and light commands are unchanged.
- The old wrapper is backed up to `Backups/Aether_PreCanvas/AetherCelestialGaleVFX.gd.txt`.
- Not run in Godot. Check whether the ribbons read as wind bands rather than soft smears, and whether the stars are too faint on bright backgrounds.

## Stroke fix (presentation change, same sheet only)

- Strokes and rings are drawn as one stretched glow per segment between consecutive points, not one round dot per point. Dots at wide point spacing read as beads. Closed rings also join the last point to the first. Widths and alphas are unchanged. The old wrapper is in the `_PreCanvas` backup folder.
- Not run in Godot. Check that the lines look continuous at fight scale.
