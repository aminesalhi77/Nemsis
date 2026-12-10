# Cheester — skeleton-first review prototype

## Current review feedback / scope

The user reviewed the original rig on their Linux PC and approved Cheester's
in-game look and connected parts. This update changes **defeat only**; the request
for a more aggressive attack is deliberately deferred to a separate part. More
mutants are now authorized for future parts, not bundled into this one.

The new defeat lasts 2.5 animation-clock seconds: pain recoil, a failed brace and
buckle with planted ankle keys, then release on frame 30 into 18 cheese/armor pieces, crumbs and a single
reactor discharge. Fragments arc down, bounce, settle above the ground and stay
until match reset. Eyes close during the pain beat. No blood/gore is added.
Normal idle, attack, hurt and flex remain connected and their approved timelines
are unchanged. The result card now waits for defeat presentation to complete.

## Review in Godot

1. Open the project in Godot 4.7.x (tested headlessly with a locally compiled
   **4.7.2.stable.custom_build** from the official source tag).
2. Open `Scenes/Dev/CheesterStudio.tscn` and press **F6 / Run Current Scene**.
3. Try IDLE, ATTACK, HURT, DEFEAT and FLEX. Pause, scrub the timeline, step
   1/24 second, adjust 0.25–2x speed, mirror facing, or display bones.
4. `JOINT OVERLAP` switches the new smooth runtime cuts versus the original
   watershed cuts. This comparison intentionally makes the old cuts' weaknesses
   visible; it does not toggle a shader.
5. Leave idle running: the torso breathes, the eyes blink independently, the
   reactor pulses, the cape follows through, and flex starts after 4–9 idle
   **animation-clock seconds**. Attack/hurt/defeat interrupt it immediately.

Look for face/neck separation, elbow and wrist gaps, duplicated armor at seams,
foot sliding, stiff recovery, and whether contact feels strong. A screen recording
at normal speed plus a slow-motion close-up is useful feedback. This is the first
reviewable rig, **not a final visual-quality signoff**.

## What changed

- Runtime `Skeleton2D`, root + 18 `Bone2D` nodes, and `AnimationPlayer` are built
  from `Cheester_Rig.json` and `Cheester_Motion.json`, not a pre-baked flipbook.
- Source seed pivots are retained in the original manifest. The motion manifest
  supplies anatomical runtime pivot overrides (especially head/neck and elbows).
- PR31's verified source PNGs in `Parts/`, master and rig manifest are unchanged. `Overlap/` contains smooth
  overlapping anatomical masks sampled from the same artwork. This repairs cuts
  through the mouth/armor and preserves the neutral silhouette; it does not invent
  hand-painted hidden surfaces or deform the mesh.
- Flat sibling paint order follows the bones' transforms. Absolute per-part draw
  ordering stays inside the fighter, without putting z=70 fists over the HUD.
- `CombatSpriteAnimator` retains its typed name, signal/wait/state/facing/size API,
  but is now an empty Sprite2D wrapper over a rig. No mutant flipbook backend runs.
- Combat, VS intro, animated detail portrait, static roster/combat/commander
  portraits and the legacy player scene no longer crop mutant sheet cells.
- All **41 mutant sheet PNGs + 41 sidecars** are removed. Stadium/referee animation
  sheets are unrelated and are intentionally retained.
- The two broken `CollectionCollectionArt.gd` preloads now point to the existing
  `CollectionSkin.gd` helper.
- Engine import revealed the old PNG sidecar helper hashed a relative disk path
  instead of the full `res://` URI. Corrected the helper and **58 existing sidecar
  cache paths**, preserving their resource UIDs and all original image pixels.
- Ground auras live under the fighter slot, not the HD art's tiny scale.

## Deliberate prototype roster policy

**Cheester is the only presentation rig.** Other roster entries deliberately use
Cheester art until he is approved and their own rigs are produced. Their original
names, IDs, combat stats, costs, inventory entries and saves are NOT deleted or
rewritten. This is a shared art placeholder, not a claim that they have been rigged.
`CharacterStats.resolve_sheet_prefix()` is retained as a legacy presentation API;
it resolves to Cheester and performs no sheet lookup.

## Motion / integration contract

| Motion | Frames | FPS | Duration | Behavior |
|---|---:|---:|---:|---|
| idle | 36 | 12 | 3.0 s | Loop, planted boots; randomized starting phase per fighter |
| attack | 16 | 24 | 0.667 s | Anticipation, contact on frame **8**, recovery |
| hurt | 10 | 24 | 0.417 s | Recoil and settle |
| defeat | 60 | 24 | 2.5 s | Pain/buckle; breakup at frame 30; settle and hold remains |
| flex | 48 | 24 | 2.0 s | Windup, open-arm flex, follow-through, return |

Timings are initial authoring choices and still need visual playtest tuning.
Each frame count describes the timeline, **not PNG frame cells**. Sparse pose keys
are interpolated by AnimationPlayer. A short blend smooths action interruptions.
The adapter advances the player manually, sharing Engine delta/hit stop and combat
speed (10 = 1x) with the frame-8 impact event. There are no deferred flex timers or
body-position tweens that can fight combat choreography. Defeat locks immediately;
`force_revive_for_new_match()` is the only unlock. `die` remains the combat alias
for the `defeat` motion. Damage, turn rules and root lunge choreography are unchanged.

`RigDefeatDebris` snapshots the exact authored release pose, including bone shear,
then samples absolute ballistic/bounce paths using a local fixed seed. It uses no
physics bodies or frame-dependent integration. Forward/backward scrubbing and a
single large delta give the same final layout as fine stepping. The source body
is hidden only after release, and reset frees all fragment nodes and restores the
connected body. A single six-second safety-bounded presentation barrier prevents
the final result card from hiding the sequence; no attack poses, damage timings,
reward calculations or battle rules are changed.

For another mutant, provide a compatible part manifest and motion JSON and call
`configure_rig(rig_path, motion_path)`. Optional `runtime_parts`, `joint_overrides`,
`blink_eyes` and `core_glow` settings separate art calibration from the runtime.
Portrait selection and the deliberate shared-Cheester resolver must be extended
when approving the next mutant. Ensure JSON files are included in export presets
(non-resource include filter `*.json`); this repository has no export preset yet.

## Reproduction

```sh
python Scripts/tools/check_rig.py
python Scripts/tools/check_cheester_runtime.py
# Update only the defeat data, leaving textures and all other motion data alone:
python Scripts/tools/build_cheester_motion.py --defeat-only
# Optional: rebuild runtime masks/motion (Pillow + numpy required):
python Scripts/tools/build_cheester_motion.py

godot --headless --editor --path . --import
godot --headless --path . --script res://Scripts/tests/test_cheester_rig.gd
godot --path . res://Scenes/Dev/CheesterStudio.tscn
```

### Evidence from this implementation session

- **Actual Godot 4.7.2 headless test: 55 assertions PASS, 0 failures.** Exercises hierarchy,
  exact detach continuity, frame-30 release, deterministic scrubbing/settling,
  ground bounds, cleanup, result-card barrier, all five animations, boot planting, chest motion/loop closure, contact timing,
  one-shot completion, flex interruption, defeat hold, reset, 2x timing, random
  flex countdown, whole-rig facing, fit scale and portrait/legacy scene loading.
- Studio, main scene and full combat scene startup smoke tests execute headlessly
  without script errors. This does not certify a complete played battle.
- Offline source rig verifier: IoU **0.9907**, **0.00%** uncovered.
- Offline new runtime bind silhouette: IoU **0.9998**, no uncovered master pixels.
  This checks neutral assembly only, not animated visual quality.
- Offline regression guard: **243 non-art functions unchanged** against `e2f70a9`.
- **No graphical engine render obtained.** X11 startup fails because the available
  virtual display reports XRender 0.10; Godot requires 0.11. Offline art inspections
  are not engine renders and are not presented as such.

The sandbox engine is a locally compiled, reduced-module build with dummy 3D
physics and no Vulkan/system-font support, not the official release executable.
The reduced build reports missing-fontconfig errors for system fallback fonts.
Startup also reports existing scene UID fallback/anchor warnings and two leaked
AudioStreamWAV/Playback objects at exit. No gameplay or unrelated audio changes
were made to suppress those warnings. GPU/mobile performance and visual fidelity
remain unverified. Engine/build/display tools live in `/tmp`, outside Git; they may
need rebuilding if the sandbox is replaced.
