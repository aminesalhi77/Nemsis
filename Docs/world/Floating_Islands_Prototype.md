# Isolated floating island prototype

`Scenes/Prototype/FloatingIslandsPrototype.tscn` assembles the existing draft
space backdrop, an upscaled uncropped island candidate, the **original**
`Portal_Vortex.png` and `GroundedPortal.gdshader`, and three distinct trial
grid guides. The portal island and bridges have no trial grids. The guides are
visible to help review alignment; they do not enable placing buildings. The
scene is isolated: it does not load or save the player's base and is not the
main world. The actual game is unchanged apart from the separately implemented
building shadows.

Positions, sizes, portal scale and three rectangles are approximate, not
production calibration. The source is 1244×864, upscaled to 2488×1728 without new authentic detail; the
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

## Temporary placement markers

The isolated prototype offers 1×1 through 4×4 buttons and a clear button.
Mouse hover shows a green or red trial footprint; clicking or tapping adds a
blue temporary marker only if that footprint fits an unoccupied allowed region.
Markers are simple colored cells, not real buildings, and are lost when the
scene exits. No purchases, building nodes, game managers or save files are
involved. Prototype guides appear after selecting a footprint and disappear when Done
is pressed; marker fills remain to represent previously placed test objects.

Mouse/touch handling and the marker controls have not been run in Godot. The
manual scene test `test_island_prototype_markers.gd` also has not been run.
The prototype still needs PC testing for input, visual alignment, sprites,
portal, camera, effects and performance; do not use it to migrate real saves.

## Building art previews

The prototype also has a selector for the 16 existing building scene types and
level. It reads a scene off-tree, copies its texture and footprint/level rules,
then frees that sample. A new sprite-only node and ground shadow represent the
art; it is not a `Building` instance and has no registration, income, upgrades,
collision, purchases or save data. The trial marker grid still controls
placement; Clear removes all temporary art and occupancy. The visual scale is
only an approximation for the draft art, not production calibration.

`test_island_building_art_preview.gd` is a manual Godot test and has not been
run. Check every scene, level art, shadow and footprint on the target PC later.
