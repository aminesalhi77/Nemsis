# Edge cleanup candidate (not integrated)

Magnified offline composites of the 4096px alpha draft showed green/cyan trim on bridge and portal masonry even though a simple green-excess count reported little contamination at the outermost edge. Those counts are not evidence of clean rendering.

`Zoom_Composite_2x_Defringed_Draft.png` is a separate, reversible experiment. `defringe_zoom_composite.py` changes only the green channel of cool-green pixels within 12 draft pixels of transparency, plus qualifying fully transparent RGB used by filtering. The rule reduces green to the larger of red or blue; alpha and visible interior pixels beyond that distance are unchanged. 58,725 visible and 6,877 transparent pixel colors changed. Genuine edge foliage or moss can also be affected; warm green contamination, cyan-looking edges, and fringes beyond this band can remain. This is not semantic stone detection or proof that all green edges are gone.

The offline verifier checks reproducibility and channel/interior/alpha invariants. Visually inspect the candidate against dark, light and saturated backgrounds at normal and close zoom, particularly bridge, portal, cliff tips and grass, before considering it for integration. No Godot rendering, mobile/PC performance, geometry alignment or saved-game behavior was tested. Existing tiles and the live world still use their previous images. Any integration requires separate review and regeneration of applicable preview tiles.

Candidate SHA-256: `b6caba25e704a4efb3e48b3331dae545c34bba90d904eaf3e27b37d29955cc99`.

## PC comparison

Open `Scenes/Prototype/ZoomAlignmentReview.tscn` in Godot and run that scene (not the main game). Press **G** to hide the grid, **E** to alternate the original and cleaned full-image drafts, and **B** to cycle space, white, gray and magenta backgrounds. Use the mouse wheel to zoom and arrow keys to pan; inspect bridge stone, portal, cliff tips and grass at normal and close zoom. The status line names the displayed draft. **T** shows the original tiles, not cleaned tiles; pressing **E** while tiled returns to full-image comparison. The full image remains loaded, so this scene is not a memory benchmark. The comparison controls are statically checked but have not been run in Godot.
