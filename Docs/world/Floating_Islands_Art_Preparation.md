# Floating island art: preparation (part 2)

This is an **offline artwork preparation**, not a new playable map. The current
world, placement grid, saves, portal sprite and shader remain unchanged.

## Sources and draft outputs

- `Assets/Environment/Source/FloatingIslands/` holds the selected island,
  space plate and spaceship concepts, preserved as editable source images.
- `Assets/Environment/FloatingIslands/Islands_Draft.png` is a chroma-keyed
  RGBA draft, kept at its source canvas size. **It is not yet game-ready:**
  the bottom of the front island is clipped at the edge of the source image,
  and the portal arch and vortex are painted into this single composition.
- `Space_Background.png` is an opaque still plate. `Spaceship.png` is a
  cropped RGBA draft without baked exhaust. Stars, spaceship movement and
  engine fire require separate runtime components in a later part.
- Original `Assets/Environment/Portal_Vortex.png` and
  `Scripts/Shaders/GroundedPortal.gdshader` are unchanged. A future map must
  reconcile the painted portal in the draft with the original artwork and
  animated overlay; do not stack two mismatched portals without calibration.

Rebuild drafts with `python Scripts/tools/prepare_floating_island_art.py`
(requires Pillow and NumPy). Chroma keying is approximate: check edges, grass,
ship transparency and any green fringing in-engine before use. The clipped
island needs a source-art repair or replacement, not a camera trick presented
as complete art. The flat single image has no independent island layers;
separate placement masks and safe save migration are still needed.

## Validation boundaries

`verify_floating_island_art.py` checks representative alpha values, sizes,
source retention, and that the active world is not switched to draft art.
These checks cannot verify visual quality, asset import, performance, portal
alignment, or placement/save behavior. PC visual and interaction tests remain
necessary. No Godot run was used to prepare or validate these files.

## Uncropped candidate (integration preparation)

`Islands_Uncropped_Candidate.png` was generated from the selected design with
space around the entire island group and a dark, empty portal opening. The
keyed draft is in `FloatingIslands/`; the preserved RGB source is alongside
the other sources. This is an alternative candidate, not a replacement for the
original selection, and has not been enabled in the game. It is only 1244 ×
864 pixels, below the original island image resolution, so it does not yet
satisfy the requested HD quality. Automated alpha-bounds checks establish a
margin, not visual correctness. PC review is needed for edges, art quality and
portal shape/alignment with the original animated vortex. The generated art
has changed some architectural details and needs approval before integration.
