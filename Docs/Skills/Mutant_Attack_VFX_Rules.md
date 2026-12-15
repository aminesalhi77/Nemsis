# Mutant attack VFX redesign rules

Apply these rules when replacing or enhancing an existing mutant attack effect.
Read `VFX_Quality_Rules.md` and `MGG_Animation_Reference.md` as well.

## Approval and identity
- Work one mutant attack at a time. Inspect the exact mutant, gene, authored
  motion, socket, delivery, release, contact, sustain and recovery first.
- Number VFX plans PL0, PL1, PL2, and so on. Plan and reason about the visual
  sequence before implementation; describe it fully and wait for user approval
  unless that attack's description was already approved. These are plan labels,
  not GitHub pull request numbers.
- Use the user's Sovereign's Cleave PR 140 + 141 result as a visual quality
  baseline, not an effect to recolor. It was liked visually; FPS, 1440p and
  phone compatibility were not established by that feedback.
- For each new or rebuilt attack VFX, the user requests at least 2,000 lines
  of attack-specific source. Use that budget for meaningful, distinct animation,
  behavior, visual layers and validation rather than filler or repeated code.
  Count and report implementation logic separately from static data, comments,
  generated tables, tests and shared integration; never present a long lookup
  table as 2,000 lines of visual/simulation logic. More code alone does not
  guarantee quality: PC review and device profiling remain necessary.
- Aim for cinematic, rich motion, a striking coherent silhouette, layered
  light, believable secondary movement, meaningful depth and clean edges.
  Shapes and flat generic trails alone are insufficient. Animated fire must
  deform internally; do not move or fade a static flame picture.
- User-supplied Terraria screenshots are visual inspiration, not assets or an
  observation of motion. Do not copy third-party artwork, effects or code.
  Do not imply video was watched when only screenshots or metadata were seen.

## Ownership and safety
- Each attack has its own native C/C++ source files for its behavior; GPU
  shaders may render energy, light and detail. Godot's 2D canvas-item pipeline
  can run a shader; it must not be confused with a flat, basic visual style.
  GDScript may connect existing clocks and sockets to the effect. Do not claim
  C/C++ alone guarantees quality or speed, or optimize for line count.
- Keep the old active presentation, approved effect and modified source as
  retrievable backups. Preserve other attacks and do not silently stack the old
  replacement under the new one. Maintain the opt-out for effects-disabled.
- Use the authored motion clock, socket, aim point and actual contact signal.
  Preserve body rig, delivery (ranged stays ranged), hit count, damage, camera,
  targeting, saves and all other combat rules. Visual follow-through never
  applies another hit. Mirror correctly and clean up on cancel/completion.
- Fail visibly when a required native library is missing or outdated; do not
  overwrite saves with partially loaded worlds. Keep platform libraries and
  license/build instructions correct and report when binaries need rebuilding.

## Quality, performance and verification
- Target 2560×1440 without pretending finite images are lossless at all zooms.
  Keep the subject and combat readable; use short, limited flashes.
- Bound effects to the relevant area and duration, cap particles/iterations,
  avoid unnecessary allocations, duplicate rendering and screen-wide passes.
  Provide an appropriate lighter path for mobile where possible. Do not require
  RTX, change project renderer defaults, or promise a frame rate or compatibility
  without measurements on the actual devices.
- Build target-native libraries, test mixed C/C++ linkage and eager dynamic
  loading where supported, validate bounded deterministic data and edge cases,
  parse changed GDScript, and check diffs. These are not Godot shader/runtime,
  performance or visual tests. Never run Godot here; the user reviews on PC.
- Keep a per-attack status and testing instructions, including both facings,
  contact, VFX toggle, cancellation, mobile profiling and save backup where
  project autoloads may write saves. Never claim quality or speedup unverified.
