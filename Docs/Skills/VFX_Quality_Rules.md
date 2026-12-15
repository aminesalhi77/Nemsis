# Nemsis 100 VFX: permanent quality rules

These rules apply to all effects in the whole-game library, including attack,
combat status, world, building, breeding, reward and UI effects. Read them
before implementation or integration. See `Docs/VFX_Library_Roadmap.md` for the
100 proposed slots and honest progress; this document is a standard, not a
claim that those effects are complete or approved.

## Artistic bar

- Aim for **high-quality, modern, fancy, lively, expressive effects** suited to
  Nemsis's dark-fantasy sci-fi world. Give each effect a clear purpose, memorable
  silhouette, layered depth, coherent color and a distinctive animated identity.
  Do not mistake a large number of effects, bigger glow or noise for quality.
- Effects must **feel alive**: design primary motion and secondary motion,
  nonuniform spacing, timing and follow-through. Fire must actually deform;
  moving, scaling or fading a static flame picture alone is not animated fire.
  Procedural animation, shader distortion, mesh deformation, particles and
  genuinely animated/appropriately licensed art are valid where appropriate.
- Separate meaningful effects: a recolor or parameter change alone is not a new
  approved effect. Each slot needs its own motion and gameplay communication.
  Reusable C/C++ samplers and shared rendering components are encouraged.
- Aim for HD-quality output at real target resolution and zoom: clean edges,
  appropriate particle density, no visible texture stretching, repeated stock
  shapes, pixelation, clipping or accidental halos. Procedural rendering is
  resolution-independent only where geometry/sampling actually supports it;
  finite raster images cannot be lossless at unlimited zoom.
- Design contrast around real game art and UI. Impacts can peak brightly for a
  short moment, but must not obscure fighters, action, text or paths. Avoid
  distracting flashes and provide reduced-intensity options where appropriate.

## Attack motion and timing

- Design a complete sequence for every attack: anticipation/cast, delivery,
  contact and release/dissipation. Pick purposeful timing and spacing, neither
  sluggish nor rushed. Each mutant, gene, delivery and attack tier should feel
  distinct. Ranged attacks stay ranged; melee reads as contact. Strong attacks
  can have more weight and scale without covering the screen.
- Anchor motion to the actual actor, socket, target and attack direction.
  Align visual contact with the existing attack impact event; do not alter hit
  frames, damage, timing, targeting or other game rules to fit the effect.
- Preserve existing character-specific rigs/animations and shared grey-ash
  defeat. Do not copy other mutants' animation systems or unlicensed artwork.
  Portal effects are explicitly outside the visual redesign scope: only size
  and alignment changes have been authorized.

## Technology, safety and evidence

- Use C/C++ for reusable bounded, deterministic motion/simulation where suitable;
  Godot/GPU shaders/particles/geometry perform rendering. Explain honestly which
  part is native. Do not assert that C/C++ or Vulkan automatically makes an
  effect better-looking or faster. Report unavailable native methods accurately.
  The game foundation and live native attacks are mandatory; do not silently
  fall back there. Lab studies may retain their separate fallback. Build binaries
  separately for each target.
- Preserve the current renderer and support game target hardware; profile and
  optimize overdraw, particle counts, allocations and shader cost. Do not change
  project renderer settings or enable new gameplay effects without review.
- Library previews must be replayable, responsive to size, isolated from gameplay,
  and have native/fallback comparison where applicable. Project autoloads may
  still autosave: warn about save backups. No preview may grant rewards, mutate
  combat, breeding, inventory, or other gameplay state.
- Offline tests cover native determinism, bounds, invalid input, fallback parity,
  cleanup/timing where possible, and static parsing. They do **not** prove Godot
  runtime behavior, shader compilation, performance, animation quality or HD
  appearance. The user will test visually on PC later; do not run Godot,
  including headless, or take screenshots.
- Track each effect separately as **planned**, **prototype**, **visually
  reviewed**, or **integrated**. Do not call an effect finished, HD, approved,
  production-ready, or all 100 complete without the relevant evidence. Preserve
  the user's existing test scenes and unrelated work.
