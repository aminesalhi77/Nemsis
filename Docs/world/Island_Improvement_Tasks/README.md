# Floating-island improvement task plan

Status: **steps 01–05 implemented provisionally; PC visual, gameplay and performance review pending.** No step is visually approved.

## Mandatory workflow

1. Read this index and the relevant numbered task file before each step. Work in order; do not silently combine steps. Explain the reasoning before coding each step and report what was actually done afterwards. Pause for the user's direction before beginning the next step.
2. Fetch and compare `origin/main` before making changes. Work on the current Arena branch, preserve unrelated work, and never force-push. The user's modified UI icons and untracked `Concepts/` are not part of this task.
3. Keep the **existing floating-island map and composition**. Do not replace it with a newly generated map or change its island geometry as a shortcut. Preserve the original moving portal, placement, economy, free Town Hall, buildings, progress, and save compatibility. Grounded saves must remain safe.
4. Do not run Godot, a headless engine, builds, or screenshots. Only run appropriate static/syntax and offline image/model checks. The user will run the game and visually test on their PC. Never present those checks as proof of engine behavior, image quality, performance, or save safety.
5. Do not discard or overwrite user save data. Any layout change must preserve existing serialized grid coordinates and footprints, or use a separately reviewed explicit, backed-up migration. If that cannot be guaranteed, stop rather than silently relocate buildings.
6. Report residual risks and actual results honestly. Full-screen quality on every device and zoom level cannot be guaranteed from finite-resolution raster art. No visual approval has been given yet.

## Steps

- [ ] [01 — Existing artwork resolution and green fringe](01-map-art.md)
- [ ] [02 — More safe buildable tiles](02-buildable-tiles.md)
- [ ] [03 — Animated space and stars](03-animated-space.md)
- [ ] [04 — Smaller, multiple spaceships](04-spaceships.md)
- [ ] [05 — Building colors and lighting](05-building-lighting.md)

Tasks are dependent: map and alpha calibration precede grid changes; background precedes ship layering. Each task includes checks and a user review gate. Update status and record the actual measurements and limitations when a step is done; do not check boxes speculatively.
