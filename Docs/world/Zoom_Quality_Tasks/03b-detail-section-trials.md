# Section-by-section map detail trials

**Status:** four generated trials, not stitched, not transparent, not active in the game, and not visually approved as a single map. The user liked the first section and requested this part-by-part approach.

The same selected 2048×2048 concept is the reference. Four 1024×1024 reference crops (x0, y0, x1, y1) were enhanced separately; their output files and SHA-256 hashes are recorded in `Scripts/tools/verify_zoom_detail_trials.py`:

- Upper-left island: `(0, 160, 1024, 1184)`.
- Front island/cliffs: `(512, 850, 1536, 1874)`.
- Right island: `(1024, 450, 2048, 1474)`.
- Portal area: `(1024, 0, 2048, 1024)`.

The crops overlap, but each output is independently generated; details, edges, colors, geometry and lighting can differ across overlaps. Do not stitch them directly without registration, seam and geometry tests, or use them as existing-map replacements. The generated images have charcoal backgrounds and need a separately reviewed alpha mask; they have not been checked against all green/gray halos. Their texture detail is invented by image generation, not recovered source detail. Each output is still 1024×1024, the same pixel dimensions as its input crop. These trials do **not** provide the higher native pixel density needed for the requested sharp maximum zoom. A higher-resolution/multi-pass method, genuinely higher-resolution creation or a reduced maximum zoom remains necessary.

## Offline geometry measurements

For each source crop versus its generated output, OpenCV SIFT feature matching with a 0.7 ratio filter and RANSAC homography at a 3-pixel threshold produced these approximate image-space inlier displacements (median / 95th percentile in pixels): upper-left 0.37 / 1.39 (775 inliers), front 0.41 / 1.56 (643), right 0.42 / 1.58 (719), portal 0.34 / 1.26 (782). This detects similarities only in matched textured areas; it does not prove alignment of every edge, grass boundary, bridge, portal or existing building. These figures are not a guarantee that independently generated sections will match each other or that saved cells will align.

`verify_zoom_detail_trials.py` verifies output dimensions, fixed hashes, reference crop bounds and that the trials are not wired into WorldMap. It does not verify seams, alpha, art quality, native detail, saves or rendering. No Godot test or screenshot was run. Before creating an actual master, validate overlap consistency and find a route to materially more resolution; retain the original concept and old map until safe integration is independently reviewed.
