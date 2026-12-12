# Isolated floating island prototype

`Scenes/Prototype/FloatingIslandsPrototype.tscn` assembles the existing draft
space backdrop, the uncropped low-resolution island candidate, the **original**
`Portal_Vortex.png` and `GroundedPortal.gdshader`, and three distinct trial
grid guides. The portal island and bridges have no trial grids. The guides are
visible to help review alignment; they do not enable placing buildings. The
scene is isolated: it does not load or save the player's base and is not the
main world. The actual game is unchanged apart from the separately implemented
building shadows.

Positions, sizes, portal scale and three rectangles are approximate, not
production calibration. The source is 1244×864, not proven HD-quality; the
original vortex and the new arch may not fit. The generated grass, bridges and
architecture do not necessarily share a perfect isometric projection. Need PC
review of visual quality, grid corners, portal appearance and fringing. If any
trial tile overlaps decorations, a bridge or an edge, adjust/remove it before
using the map. Verify capacity and 4×4 footprints, and use per-cell masks if
rectangles cannot fit the actual grass.

Once artwork and layout are approved, production integration still requires
camera and background positioning, touch input, tile placement/move/upgrade
rules, occupancy, z-order, and robust legacy save migration/recovery. The
portal must remain animated. No migration is implemented here.

`verify_floating_island_prototype.py` is static; `gdparse` checks syntax only.
No Godot scene, rendering, performance or interaction was tested here.
