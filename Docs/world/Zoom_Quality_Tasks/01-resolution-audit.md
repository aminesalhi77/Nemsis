# 01 — Resolution and alignment audit

**Status:** offline audit complete; concept and proposed approach are not yet integrated or visually tested in Godot.

## Evidence

- User-selected concept reference: `Assets/Environment/Source/FloatingIslands/Zoom_Concept_Reference.png`, 2048×2048 RGB, no alpha. It has a dark, slightly varying background; removing a single flat color will not create a clean transparent image. No new art has replaced the playable map.
- Current live map: `Assets/Environment/FloatingIslands/Islands_Upscaled_Defringed.png`, 2488×1728 RGBA, derived from the 1244×864 source using a 2× super-resolution step. Same-size upscaling does not add verifiable original detail. Uncompressed RGBA for this one texture is approximately 16.4 MiB, excluding import/mipmap/renderer overhead.
- `WorldMap.gd` maps the image to 1244×864 art units using `ISLAND_SCALE = 64/36`; the image is drawn at half-resolution in art units. At the configured 1920×1080 reference viewport the calculated fit zoom is about 0.868 and the current x2 texture maps to about 0.772 display pixels per texture pixel. At maximum zoom 3.0 it maps to about 2.667 display pixels per texture pixel, so the renderer must magnify it. Actual viewport scaling and device pixel density may change the visible result.
- At the same reference mapping, roughly 2.667 times the current texture's width and height (about 6635×4608) would be required to reach one texel per display pixel at max zoom if the content were genuinely authored at that detail. At 4 bytes/pixel this is roughly 117 MiB uncompressed for one image, before mipmaps and overhead; a bigger file or interpolation alone does not add real information. Mobile budgets and device limits must be measured.
- The square concept shows the same general four-island arrangement but was generated separately with different framing, edges, structures, bridges and portal placement. Existing tile coordinates and old save positions cannot be assumed to align. Its dark background is not transparent and its edge treatment is not verified.
- The prior numeric cleanup preserved opaque pixels and did not fix the green outline shown in the user's PC screenshot. Previous guards did not establish that the full edge was clean. Do not treat their pass results as visual approval.

## Decision for the next step

Prepare the same selected concept as a **non-live** candidate: isolate the silhouette, including enclosed bridge gaps; evaluate segmentation against dark rock, grass, thin structures and green fringes. Retain the source, build reproducible masks, record thresholds and quantitative error checks, and request visual review. Do not change the live map or promise zero halos from numbers alone. Then evaluate a detailed master and tiled/mipmapped prototype against the actual camera and memory budget. The space background and existing ships remain unchanged in this audit.
