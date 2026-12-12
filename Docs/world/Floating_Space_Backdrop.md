# Floating space background (part 4)

`FloatingSpaceBackdrop.gd` is an opt-in visual-only Node2D. It creates a still
space plate, the shared blinking star field, and a ship crossing the background
with a gentle vertical drift. `SpaceshipEngineFX.gd` draws the animated engine
flame separately from the ship image; it uses no particle or fire image. The
ship and its flame wrap outside the field edges. Redraw-heavy star/flame effects
are capped at 24 redraws per second; ship movement uses frame delta.

This is **not wired to the current world**. The background needs camera and
art alignment, layering, scale, actual in-engine performance checks, and PC
visual review when integrated. No runtime or frame-rate measurements were made.
The spaceships, stars and fire do not change gameplay or saves.

The present world still uses `Portal_Vortex.png` with `GroundedPortal.gdshader`.
These were not replaced. The new island concept has a painted vortex: the
future implementation must remove or reconcile that artwork and calibrate the
old animated vortex at the portal arch, without a doubled or static portal.

There must be separate placement areas for each island. The policy groundwork
supports multiple regions and refuses a footprint spanning islands, but actual
regions, precise tile masks and saved-world migration are not yet connected.

`test_floating_space_backdrop.gd` is for a manual Godot run later. Static
checks and `gdparse` do not verify rendering, imports, travel direction, glow,
portal alignment, fringing, or performance on the target PC.
