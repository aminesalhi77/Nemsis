# Alignment review scene

**Status:** isolated review scene prepared; not run or visually approved. The playable map and serialized cells remain unchanged.

`Scenes/Prototype/ZoomAlignmentReview.tscn` renders the selected 4096px art at 2048 concept units, overlays the current 194 tile diamonds projected using the rounded proposed affine matrix, and approximates the existing animated portal location/scale. It uses the selected dark space plate, existing ships and procedural effects. Green indicates that sampled pixels passed the crude grass-color filter; amber means one or more samples did not. **Neither color guarantees whether an actual building or footprint is valid**; color checks may flag shadows, grass-colored paths or other misleading details. The projected matrix and portal scaling are candidates, not approved gameplay coordinates.

The diagnostic data is generated reproducibly from the art and layout into `Zoom_Alignment_Review.json` by `build_zoom_alignment_review.py`. It records hashes of both inputs. Because this preview uses a rounded matrix, it flags 12 upper-left + 7 front + 20 right = **39** cells with the premultiplied-alpha reduction; this differs from both the earlier Lanczos preview (40) and the newly fitted full-precision audit (37). `verify_zoom_alignment_review.py` detects changed source hashes and validates expected matrix/counts and that this scene isn't referenced by the playable world. Rerun the generator and review the results if the layout, art or transform changes; do not silently treat stale data as valid.

The scene script has no game-manager/save calls and supports mouse-wheel zoom and arrow-key panning, but project-wide autoloads may still load or save data when Godot runs a scene. Back up the user save folder before running any Godot project test. The scene does not test real placement, building art extents, save/reload, mobile touch or runtime memory; it loads the full 4096px draft (~64 MiB uncompressed RGBA before overhead). Its portal approximation, alpha fringe and all tiles still require PC inspection. Do not treat a clean view as approval of lossless zoom or every saved building.

`gdparse`, review-data, alpha, live-world isolation and fantasy-space static checks passed. No Godot, screenshot or live-save test was run.

## Warning comparison and 4×4 visual guide

`compare_zoom_warning_samples.py` compares the same 25-point locations on old and candidate art for the 39 rounded-transform warning cells. It reports 16 + 10 + 41 = **67 failing samples** in the candidate. All 67 had alpha ≥250, so none of those specific samples was flagged for transparency; all passed the same grass-color proxy on the old artwork. This rules out transparency as the reason for those particular warnings, but it does **not** establish that the new pixels are safe grass: generated terrain colors and actual features differ, and the heuristic cannot semantically distinguish dirt, shadow, paths or vegetation. All 39 cells remain review warnings.

The review scene now draws a cursor-following 4×4 outline, using the current island rectangle and the candidate transform. White means the rectangle fits the numerical island bounds; red means it extends beyond them. This is **only a visual boundary guide**: it ignores buildings, occupancy, actual art, color-warning cells, upgrade logic, save data and real placement. It does not interact with or instantiate a building. Wheel zoom and arrow pan still work. The source alpha can still have untested edge issues and the 4096px draft remains an upscale.

The comparison, review, isolation and world integration static/model checks passed; `gdparse` passed. Godot was not run and project autoloads may touch saves during user tests. Visual placement and save review remain required.

## Edge inspection controls

The review scene now uses **B** to cycle between the selected animated space and white, gray and magenta backgrounds; **G** hides or shows the grid and footprint guide. These controls help detect dark or green halos against contrasting colors, but are not themselves a cleanup or a guarantee. The diagnostic pipeline now downsamples RGBA in premultiplied-alpha space; the former Pillow resize could create artificial bright green in near-zero-alpha pixels. The user must still inspect the full-resolution art and actual Godot filtering.

## Compare full-image and tiled rendering

The scene now has a **T** key to switch between the single 4096px draft sprite and the isolated on-demand tile renderer, keeping the same camera, portal approximation, warning grid, background and 4×4 guide. The status label reports tiled LOD and missing-tile count. Toggling back frees the preview's active tile sprites; the full image resource remains preloaded, so **this combined scene is not a valid memory benchmark**. Use the dedicated tiled preview for memory experiments, and measure actual memory in Godot on target hardware.

This change is a review aid only. Static checks verified source/tile hashes and pixel cores, code wiring and the unchanged live-world reference; `gdparse` passed. Godot was not run, so rendering, tile seams, import, keyboard controls, memory and portal alignment remain unverified. The candidate is still not active in the playable world, 39 cells remain color warnings, and no save migration is performed.

## Closer zoom inspection

The wheel range is now 0.35–6.0 in this isolated review; keys **1**, **2**, and **3** set camera zoom to 1, 3, and 6, respectively. The status line displays the current value. At the review sprite's 0.5 scale, these correspond nominally to 0.5, 1.5, and 3 display pixels per 4096px draft texel before viewport scaling or filtering. Zoom 3 is a useful *approximation*, not an exact match to the live camera's maximum: the old art and candidate use different scales and an approximate, nonuniform alignment. Zoom 6 is deliberately beyond normal scrutiny and exposes upscaling artifacts; it does not add detail.

Both full-size image textures are preloaded for the edge toggle, potentially around 128 MiB uncompressed together before mipmaps, GPU copies and other overhead. Tiled mode still retains them, so this scene is not a device memory or performance benchmark. Back up saves before running the project because autoloads may act even in a prototype scene. Presets, import/rendering and actual performance remain untested in Godot.

## Compare old and candidate geometry

Press **O** to switch between the actual live floating-island image and the selected candidate at the same review camera position. The old image is displayed at half texture scale (its 2488×1728 texture represents the old 1244×864 coordinates), under the same provisional affine transform used by the grid. This makes discrepancies in terrain and grid positions easier to inspect; it is not a capture of the actual live camera or proof of equivalent placement. The portal is still only the review approximation. **Amber and green samples are always the candidate's warnings**, even while old art is displayed; neither confirms safe placement. Pressing **O** in tiled mode exits to a full-image comparison, while **E** selects a candidate edge draft and **T** selects the original candidate tile set.

Inspect the island boundaries, bridge, portal and each flagged cell, then review actual building footprints and saved layouts separately before any integration. The scene still does not load saved buildings or execute placement. The old-art toggle adds another preloaded texture and is not a memory benchmark. `gdparse` and static wiring checks passed; no Godot rendering, input or real-save validation was performed.

## Warning overlap for larger footprints (offline model)

`audit_zoom_footprint_warnings.py` counts in-bounds square anchors whose footprint contains at least one of the candidate's existing warning cells. It verifies the review's layout/art hashes before counting; examples and bounds are self-checked. Results are **overlapping anchors / total in-bounds anchors**, not blocked spaces:

| Island | 1×1 | 2×2 | 3×3 | 4×4 |
| --- | ---: | ---: | ---: | ---: |
| Upper left | 12/64 | 28/49 | 31/36 | 25/25 |
| Front | 7/81 | 16/64 | 17/49 | 17/36 |
| Right | 20/49 | 22/36 | 21/25 | 15/16 |

The warning heuristic flags uncertain colors, not proven hazards, and a warning-free footprint is not proven safe. Counts ignore existing buildings, art boundaries between sample points, collisions, visual extents, rotations, save state and actual game placement rules; do not use them as capacity estimates or to alter saves. The large overlap makes visual review of actual large buildings especially important before approving the transform.
