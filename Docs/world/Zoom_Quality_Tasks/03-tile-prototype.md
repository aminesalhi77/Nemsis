# 03 — Offline zoom tile prototype

**Status:** offline prototype complete; no runtime streamer, high-detail master or visual approval. The live game is unchanged.

## Reasoning and result

`prototype_zoom_tiles.py` splits the exact transparent concept draft into 512×512 pixel cores with four-pixel gutters from real neighboring image pixels. It creates three image levels: 2048×2048 (16 tiles), 1024×1024 (4 tiles), and 512×512 (1 tile). Lower levels use area sampling in premultiplied-alpha space, avoiding bleed from RGB in fully transparent pixels; stored PNGs are straight alpha. The manifest records dimensions, core positions and source SHA-256. Outputs go into disposable `.cache/zoom_concept_tiles`, not the repository or live scene.

`verify_zoom_tile_prototype.py` loaded every generated tile, checked exact core reconstruction at each level and checked the gutters against neighbor source pixels, including outer edges. Full-detail reconstruction matched the 2048×2048 input RGBA pixel for pixel; an artificial transparent-green/red test confirmed the reduction did not bring hidden green into the red pixel. These are offline array tests only. Godot may sample, filter, import, mipmap and composite differently; actual tile borders, transitions and alpha edges need PC inspection.

The source remains only 2048×2048 and has the unresolved dark-edge mask issues described in step 02. **This does not solve the user's sharp-zoom goal.** Tiling cannot create detail. The previously measured live-map budget is roughly 6635×4608 genuinely detailed pixels to reach one texel per screen pixel at maximum 1920×1080-reference zoom; the square concept has different framing, so a precise budget for it requires an approved alignment and coverage. Upscaling a 2048 image to those dimensions would interpolate or invent detail, not be lossless. Options for further work are a genuinely higher-detail source/master, a carefully art-directed multi-part reconstruction preserving the chosen concept, or a reduced maximum zoom; choose based on visual and performance review rather than claiming any is lossless.

Each full 520×520 RGBA tile is approximately 1.03 MiB uncompressed; all 21 tile images together would be roughly 21.7 MiB before import/mipmap/driver overhead. A runtime that loaded all tiles eagerly would not save that memory. Real savings would require measured, bounded viewport-aware loading/unloading, cache policies and careful LOD transitions, with GPU texture limits and mobile performance tested in Godot. No such runtime implementation has been added.

## Validation

Generator and verifier passed on the exact source; source-segmentation guard passed and Python scripts passed `py_compile`. Generated tile files were deleted after the test to avoid checking in disposable artifacts. No Godot engine, screenshot, runtime rendering, loading/unloading, mobile testing or user-save access occurred. The edge draft remains unapproved. Do not integrate these tiles into the playable map based on these checks.
