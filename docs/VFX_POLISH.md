# VFX-only polish — all six attacks

The user approved the heavier attacks and requested richer VFX for **all six**, not
just the sword. This pass changes effect rendering only. The approved body poses,
rigs, delivery trajectories, contact/release frames, recovery, battle controls,
primary-element damage/status math, mana, saves, progression and compact defeat
remain byte-identical to commit `122ae24`.

## Effect changes

| Attack | VFX polish |
|---|---|
| Sovereign’s Cleave | Translucent spectral blade ribbon with inner-to-outer vertex-color fade, narrow luminous edge, tip glint, crossing cut flash and faceted violet/cyan crystal splinters. Actual sampled blade positions still define the trail. |
| Voidflame Breath | Layered turbulent flame filaments, advected soft flame lobes, rolling dark vapor, drifting embers and sustained burning-vapor impact. Mouth emission and target arrival remain on their approved frames. |
| Aetherfall Execution | Curved slipstreams and star motes around the lower body, broken takeoff rings/dust, pale blade light, layered flattened landing fronts, rising dust and crystal fragments. No wings added. |
| Faultbreaker | Connected depth/glow fissures with short branches, staggered faceted dark rocks, pale mineral edges, launch dust and stronger target eruption. Expired crack segments no longer reconnect to the origin. |
| Reactor Knuckle | Soft fist charge, orbiting motes, short electrical filaments, directional pressure streaks, forward impulse arcs, brief hot flare and cooling cyan sparks. |
| Rindquake | Warm ground-light, branched fractures, ballistic golden rind/cheese-colored chunks with dark marks, dust rolls and a flattened impact front. Distinct materials from the dragon's mineral eruption. |

This is not a blanket increase in particle count or screen brightness. Wide blade
fills remain translucent, hot flashes are short and localized, and smoke/materials
use normal alpha blending. Only light/filament batches are additive. No camera
flash, new shake or world-environment bloom dependency is added.

## Original texture assets

`Assets/VFX/Attacks/` contains four small, original 256×256 RGBA PNGs:
`SoftGlow`, `SmokeWisp`, `StarFlare`, `Spark`. Together they are under 40 KiB on disk
and about 1 MiB uncompressed RGBA. All have fully transparent borders. They are
procedurally authored with Pillow/numpy, with a fixed seed for the smoke field;
no downloaded packs, external licenses, baked GIFs, video or sprite sheets are used.
A GIF would have its own playback clock, which is inappropriate for these
scrubbable, speed-controlled contact effects.

Rebuild with:

```sh
python Scripts/tools/build_attack_vfx_textures.py
```

## Runtime structure

- `AttackVFX.gd`: preserves the existing setup/sample/enable API, reads the approved
  animation time, physical socket positions and world-space anchors, and owns two
  reusable render layers. It does not advance the body or any gameplay clock.
- `AttackVFXComposer.gd`: produces inspectable render-command packets from absolute
  time. All smoke, sparks, rock flight, glints and fades reconstruct after backward
  scrubbing. There are no per-particle nodes, RNG calls, wall-clock reads or timers.
- `AttackVFXLayer.gd`: replays either normal-alpha material commands or additive
  light commands using native CanvasItem drawing and the four cached textures.
  This works without a separate shader pack or HDR/bloom requirement.

The existing director still controls arrival, target reaction, hit-stop, interruption
and cleanup. VFX off clears both batches, and switching it back on reconstructs the
same packet without restarting/moving the actor. Subpixel/near-zero-area facets
are culled to prevent invalid polygon triangulation at the very end of a fade.

## Review

Pull the current working branch, allow Godot imports to complete, and open:

- `Scenes/Dev/SovereignStudio.tscn` — F6, test all four named attacks.
- `Scenes/Dev/CheesterStudio.tscn` — F6, test both named attacks.

Compare VFX on/off, 0.25×/1×/2×, both facing directions, scrub and single-step.
Look specifically at blade readability, whether breath reads as flame rather than
a rigid laser, material differences in both ground attacks, dust visibility over
the actual arena, landing readability, electrical impact and whether the effects
hide the approved character motion. Also test in battle against the real arena
background. Written feedback is enough; no recording/ZIP is needed.

## Verification and evidence limits

```sh
godot --headless --editor --path . --import
godot --headless --path . --script res://Scripts/tests/test_attack_vfx.gd
# Also rerun the existing 235 assertions:
godot --headless --path . --script res://Scripts/tests/test_cheester_rig.gd
godot --headless --path . --script res://Scripts/tests/test_mutant_presentations.gd
godot --headless --path . --script res://Scripts/tests/test_authored_attacks.gd
godot --headless --path . --script res://Scripts/tests/test_gene_move_picker.gd
python Scripts/tools/check_vfx_scope.py
```

Final headless run: **323 assertions passed, zero failures** (the unchanged
235 existing checks plus 88 new VFX checks). The new VFX suite has **88 assertions**. It loads real imported textures, samples
all six complete timelines at 48 Hz, validates finite/nondegenerate geometry and
color alpha, verifies no target-impact packet before the approved contact, checks
exact backward-scrub and zero-delta reconstruction, VFX off/on, two-batch ownership,
cleanup, and real normal/mirrored studio attachment. Measured peak in those samples:
**289 commands / 648 vector vertices**, plus the normal sprite quads; this is a
bounded work check, not an on-device FPS claim. Hard test ceiling: 400 commands /
3200 vector vertices. Existing attack/identity/save/UI suites must still pass.

`check_vfx_scope.py` compares 19 approved rig/motion/delivery/contact/UI/catalog/
combat/save files byte-for-byte and restricts the patch to VFX/assets/tests/docs.
The older HUD checker still has its known three pre-existing source-pattern failures;
this pass does not edit the HUD or hide those failures.

**Graphical review is still required.** Godot 4.7.2 is exercised headlessly here;
this sandbox still lacks a compatible graphical X server. Render-packet tests and
offline composites used for authoring diagnostics are not actual engine-rendered
animation/VFX footage or visual-quality signoff. No such footage is claimed or
committed. Existing reduced-build fontconfig/dummy-3D/two shutdown ObjectDB-leak
warnings remain unrelated to this effect-only pass.
