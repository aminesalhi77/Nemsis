# 04 — Candidate alignment and placement audit

**Status:** initial offline investigation complete; alignment is **not approved** and the new map remains non-live. No saved buildings or grid positions were changed.

## Method and observations

`audit_zoom_concept_alignment.py` compares the current 1244×864 keyed live-map source with the candidate 4096px alpha draft resized to its original 2048×2048 concept coordinate space. Both are composited numerically onto neutral gray for SIFT feature extraction; 0.7 ratio-filtered matches are fitted with a 2D affine transform using RANSAC (4px threshold). With this environment it returned approximately:

```
new_x = 1.9357 * old_x + 0.0005 * old_y - 180.3147
new_y = 0.0004 * old_x + 2.0441 * old_y + 124.7324
```

There were 176 feature matches, 144 retained RANSAC inliers, with inlier residual p50 1.40px and p95 3.10px in 2048px candidate coordinates. This is useful evidence of broad similarity, **not** proof that walls, grass, bridges or portal align everywhere: feature matching may ignore weakly textured or changed areas, rejected points, and local warps. It is also not an approved Godot transform.

The existing 194 cells were each sampled at 25 interior points, after the fitted transform. A sampled pixel was classified as possible grass only when alpha ≥250 and `green > red × 1.07` and `green > blue × 1.2`:

| Island | Cells | Samples | Samples not passing proxy | Affected cells |
|---|---:|---:|---:|---:|
| Upper left | 64 | 1600 | 17 | 11 |
| Front | 81 | 2025 | 13 | 8 |
| Right | 49 | 1225 | 39 | 18 |

No samples fell outside the image. This color heuristic is not semantic grass segmentation: shadows or path highlights may fail, and green art might pass outside usable terrain. These are warnings to investigate, not proven invalid tiles. Building art can extend beyond footprints and is not tested by these samples. The current portal center `(949,111)` maps approximately to `(1656.75,352.01)` in the 2048px candidate, but the arch/vortex alignment still needs PC review.

## Safety and next work

The live world still references `Islands_Upscaled_Defringed.png`. Existing island IDs, origins, axes, sizes, global cell addresses, portal logic and save serialization were not changed; there is no new remapping or migration. `verify_zoom_alignment_safety.py`, existing capacity, adapter and integration guards passed; diagnostic Python files passed `py_compile`. None are Godot render, placement, save/reload or performance tests.

Before integrating, inspect affected tile cells and complete footprints on the rendered candidate, including art overlap, all portal edges, touch and movement. Refine the transform or art where necessary **without changing saved coordinates**, and test old saves with a backup. If that cannot be achieved, request explicit approval for a separately designed migration. Edge alpha and high-resolution quality are also unapproved. No Godot engine or screenshot was run.

## Downsampling correction

The first audit used Pillow Lanczos on straight RGBA; reinspection found that near-zero-alpha pixels could acquire artificial bright green when resized. The figures above use premultiplied-alpha area reduction instead. These two filters differ slightly in the fitted transform and warning counts; the old Lanczos numbers are historical, not current. The review scene intentionally retains its separately rounded trial transform pending visual calibration. No filter or threshold proves the absence of green fringe in Godot.
