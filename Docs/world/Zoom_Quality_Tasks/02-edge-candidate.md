# 02 — Transparent concept draft

**Status: draft prepared, not production-ready or visually approved.** The live map and saves are untouched. This is a segmentation experiment, not a high-detail master and not a zero-fringe guarantee.

## Method and findings

`Zoom_Concept_Keyed_Draft.png` is derived from the exact 2048×2048 `Zoom_Concept_Reference.png`. `prepare_zoom_concept_candidate.py` verifies its SHA-256 first. A mask identifies pixels within five RGB levels of charcoal `(47,48,53)` and removes only components connected to four outer corners and two manually identified enclosed bridge gaps. A roughly two-pixel interior alpha transition softens the edge. Fully hidden RGB is zeroed. All fully opaque pixels retain source RGB exactly; no live map coordinates or assets are modified.

Initial threshold 8 visibly damaged parts of dark cliff tips; threshold 5 reduced the apparent damage in the offline image viewer. The background and foreground have overlapping colors, so this method still can miss charcoal halo or delete similar-colored cliff details. The silhouette and fine structures need close inspection over bright and dark backgrounds, particularly at cliff tips and bridges. This is **not** proof of clean edges, and no visual test in Godot has occurred.

Numerical output: 2,584,645 fully transparent, 1,584,715 fully opaque and 24,944 partially transparent pixels. Four outer-corner and two opening samples are transparent, and four selected grass/rock samples are opaque. Within three pixels of transparency, 1,183 visible pixels have green exceeding red and blue by >20; four exceed >40, and none exceed >60. Some may be legitimate foreground; these counts neither prove nor disprove a green halo. No opaque green pixels were arbitrarily removed because that risks destroying grass or details.

## Checks and next action

`verify_zoom_concept_candidate.py` passes reproducibility, source hash, alpha samples, unmodified fully opaque RGB and non-integration checks. Python files passed `py_compile`. No Godot, screenshot, save, mobile, GPU or quality test ran. Before using this draft, improve/validate the mask if needed, inspect against the actual space background, and preserve/rework any missing details. The selected concept is 2048×2048; no new native detail or resolution has been added. Step 03 must not mistake this draft for a high-resolution master.
