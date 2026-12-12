# Full-resolution tile and viewport model

**Status:** offline experiment only; no Godot renderer, runtime streaming, GPU memory measurement, or live-map change.

The existing non-live 4096×4096 alpha draft was split into 512×512 cores with four-pixel neighbor gutters. Four premultiplied-alpha levels produced **64 + 16 + 4 + 1 = 85** temporary PNG tiles. For all tiles, the verifier compared every pixel of every core and gutter to its corresponding level; the level-zero core data is pixel-identical to the 4096px draft. The algorithm reduces alpha in 128-row strips to bound temporary float-array memory. Temporary outputs were removed after checks; the source and reproducible scripts remain.

The viewport model assumes a 2048×2048 logical concept, a 4096px draft, a 512px core and a quality-first level selection; it samples 1920×1080, 1080×1920 and 2560×1080 viewports across selected zooms (0.5–3.0) and camera centers at 128-unit increments. The maximum **sampled** visible count was **40** at 2560×1080, zoom 1.25, approximately 41.26 MiB of 520×520 uncompressed RGBA tiles, excluding mipmaps, prefetch, crossfade/LOD overlap, import, CPU copies and GPU overhead. An initial test budget of 32 visible tiles failed; it is not safe to claim that budget works. The sampled result is not an exhaustive bound or a mobile VRAM measurement. At maximum simulated zoom 3, the 4096px image would still magnify each output texel by 1.5 display pixels under this simplified mapping; its section detail was generated at 2048 concept pixels, so the extra 2× pixels are estimates, not lossless source detail.

## Before any implementation in the playable map

- Design and test actual bounded loading/unloading, cache policy, prefetch, mipmap/LOD transition and tile-import handling. The model loads nothing and has no crossfade, device-density or real camera-transform support. A hard 32-tile cap could omit visible tiles; reducing quality under pressure would need an explicit policy and user review.
- Refine candidate transparency and visual seams, address the 39 projected tile warnings, align the portal and preserve current save coordinates. Do not activate this art merely because reconstruction is exact.
- Obtain genuinely higher-detail source art if required for sharper maximum zoom, or explicitly review a lower maximum zoom and quality/performance compromise. No finite raster supplies infinite SVG-like zoom.
- Verify GPU limits, rendering, device aspect ratios, performance and saved buildings in Godot on the user's PC/mobile with backups. No engine, screenshot, runtime or save test was run here.
