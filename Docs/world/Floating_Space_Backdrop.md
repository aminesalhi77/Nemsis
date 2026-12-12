# Floating space background (part 4)

`FloatingSpaceBackdrop.gd` is an opt-in visual-only Node2D. It creates a still
space plate, the shared blinking star field, and a ship crossing the background
with a gentle vertical drift. `SpaceshipEngineFX.gd` draws the animated engine
flame separately from the ship image; it uses no particle or fire image. The
ship and its flame wrap outside the field edges. Redraw-heavy star/flame effects
are capped at 24 redraws per second; ship movement uses frame delta.

The opt-in island world now uses this backdrop. Camera and art alignment,
layering, scale, actual in-engine performance and PC visual review remain
unverified. No runtime or frame-rate measurements were made.
The spaceships, stars and fire do not change gameplay or saves.

Both worlds use `Portal_Vortex.png` with `GroundedPortal.gdshader`. The
uncropped island candidate has an empty opening with the original moving vortex
layered over it; the alignment remains an approximation requiring PC review.
The opt-in island world uses three separate trial-calibrated placement areas;
see `Floating_Islands_Integration.md` for migration and remaining limitations.

`test_floating_space_backdrop.gd` is for a manual Godot run later. Static
checks and `gdparse` do not verify rendering, imports, travel direction, glow,
portal alignment, fringing, or performance on the target PC.
