# Feathered high-resolution concept draft

**Status:** 4096×4096 RGB non-live draft; not transparent, not a playable map, not visually approved, and not a genuinely native-resolution master. The selected concept and all four individual generated trials are retained.

## Assembly

`assemble_zoom_detail_draft.py` blends each 1024×1024 trial at its recorded original crop position. A 96-pixel smooth feather transitions into the selected original concept at crop edges; overlaps are weighted, and uncovered regions use the original. This deliberately avoids hard rectangle boundaries, including the two pairs without overlapping crops, but may introduce blur, ghosts or inconsistent texture. The first full-image model attempt terminated without an output, likely from memory pressure; the current script uses 128-row composition strips and 256-pixel model cores with 24-pixel halos. It applies the vendored Apache-2.0 FSRCNN model to produce `Zoom_Composite_2x_Draft.png` (4096×4096 RGB).

The detailed sections were individually generated at 1024 pixels from 1024-pixel crops; upscaling to 4096 adds estimated pixels, not authentic native detail or lossless infinite zoom. The image is approximately 13 MiB on disk and ~48 MiB uncompressed RGB (~64 MiB if imported RGBA), before mipmaps and renderer overhead. It must not be loaded eagerly on mobile without measuring GPU memory and performance. It still has a dark background and does not have a verified alpha mask, so no claim is made about green or dark halo removal.

## Join and quality checks

Before blending, overlapping output-section mean absolute RGB differences were 13.70 (upper-left/front), 10.17 (front/right), 18.23 (front/portal) and 12.39 (right/portal), on a 0–255 scale. Upper-left/right and upper-left/portal do not overlap. The feather reduces abrupt transitions but the differences demonstrate that consistent structure and colors cannot be guaranteed by arithmetic alone. Detailed feature matching and edge/bridge/user visual approval remain necessary.

`verify_zoom_composite_draft.py` verifies source/trial hashes, draft dimensions and a feather property. A 512×512 sample enlarged whole versus with overlapping blocks differed by at most 1 RGB level (42 of 3,145,728 channel values differed); this tests one sample only, not all seams and not independently generated section joins. The composite looked like connected islands in the offline image viewer, but this is not proof of seam quality at every zoom or background. No Godot engine, screenshot, runtime, save or mobile test occurred. Next, inspect the candidate with the user, refine joins and alpha without erasing cliffs, and address actual source-detail limits before any live integration.
