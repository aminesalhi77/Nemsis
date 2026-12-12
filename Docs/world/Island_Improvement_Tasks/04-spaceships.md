# 04 — Smaller, multiple moving spaceships

**Status:** provisional implementation; awaiting PC visual review. **Depends on:** step 03's layered space background. **Review gate:** user reviews ship motion before step 05.

## Reasoning and objective

Keep the current ship art, but make ships smaller and add multiple independently moving ships in the background. Existing engine fire is a separate procedural effect and must remain separate, not baked into the ship image. Extra ships should create depth without crowding islands or distracting from play.

## Tasks

- [ ] Inspect existing ship scale, original art orientation, path, travel wrap, background z-order and engine nozzle attachment. Compare actual current scale, rather than assuming an earlier change was sufficient.
- [ ] Add a small bounded number of ships with varied smaller scales, speeds and paths. Keep them behind the islands, with engine effects positioned/scaled correctly for each ship. Avoid popping within the visible camera area, especially at extreme aspect ratios and zooms.
- [ ] Keep motion frame-rate independent, visual-only, and performant; no input, collision or save interaction. Avoid unbounded nodes, shaders or per-frame allocations.
- [ ] Add/update static/model checks for count bounds, independent paths, travel/wrap coverage, correct layer ordering, engine attachment/scaling and unchanged gameplay. Run existing relevant guards.

## Acceptance and review

User confirms ships are visibly smaller, independently moving, correctly oriented and layered, and that flames look attached and animate. Static checks do not establish visual size, clipping or performance.

## Work in progress — awaiting user visual review

The prior ship used the existing 684×263 image at scale 0.14, travelling to the right with a separate procedural flame. The new fixed fleet uses the same texture at scales 0.09, 0.0702 and 0.0558, with three distinct lanes, phases and speeds (28, 19.6 and 35 field units per second at defaults). Each vessel has its own scaled nozzle offset and separately animated engine, and all are behind the islands. Motion uses elapsed delta, not frame count; no ships are spawned dynamically after setup.

Wrap endpoints are outside the whole space field. For the playable map that field already extends 420 art units beyond each side of the map bounds; the hull/flame fit in the additional ship margin under the default scale. The numerical check covers these default bounds, not a rendered viewport or arbitrary externally modified exported values. Updated manual engine tests were syntax-checked but not run. Static guards passed; actual orientation, visibility, size, flame attachment, loop behavior and mobile performance still require Godot review by the user. Previous step reviews remain outstanding.
