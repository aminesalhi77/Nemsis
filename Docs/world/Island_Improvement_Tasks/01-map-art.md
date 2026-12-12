# 01 — Existing map: resolution and green fringe

**Status:** provisional implementation; awaiting PC visual review. **Depends on:** none. **Review gate:** user reviews the result before step 02.

## Reasoning and objective

The current live map uses `Assets/Environment/FloatingIslands/Islands_Upscaled_Candidate.png` at 2488×1728, derived from a 1244×864 image; stretching an upscaled raster cannot create unlimited real detail. The user develops at 1920×1080 and wants the same existing map to look sharp on PC and mobile, with green pixels removed at the outer transparent edge. Retain the art composition, silhouette, orientation, and logical coordinate system. No replacement map or redesigned islands.

## Tasks

- [ ] Inspect the current live texture, source, prior processing scripts, alpha, filtering/import settings, display transform and camera zoom limits. Record original and output dimensions and texture memory implications; check what is actually visible rather than assume the cause of blur.
- [ ] Locate edge-connected green/chroma contamination specifically at the transparent silhouette. Preserve legitimate green grass, bridge areas, thin details and alpha. A black-outline/corner flood-fill approach may be used only if the actual source has a reliable outline/background for it; don't assume a nonexistent black boundary or flood away grass. Account for interior transparent gaps separately and avoid visible halos.
- [ ] Produce a reproducible non-destructive candidate from the **existing** source and retain the originals. Compare suitable enhancement/filtering methods; never claim that AI upscaling reconstructs actual native detail. Keep logical dimensions and portal/grid mapping unchanged. Consider mobile texture-size and memory constraints, compression, filtering and fallback; don't promise identical quality at arbitrary zoom/resolution.
- [ ] Validate alpha, edge-color and background-connected pixels, interior preservation, dimensions, aspect ratio, deterministic generation and unchanged coordinate transforms. Compare before/after numerically, including potential green fringes and unintended grass loss; report algorithm thresholds and limitations.
- [ ] Run relevant existing image/static guards, plus syntax checks on any changed scripts; update or add guards as appropriate. Do not use the Godot engine.

## Acceptance and review

The same map is used; portal, islands, grid anchors, saves and gameplay are unchanged. User checks edges over the animated dark background, portal alignment, grass and detail at 1920×1080 and representative mobile aspect/zoom sizes. Offline tests cannot guarantee no halo or equal perceived sharpness on all devices. Record PC observations and any unresolved issues before proceeding.

## Work in progress — awaiting user visual review

The same original 1244×864 map and its existing 2488×1728 FSRCNN upscale were retained. The live map now references a separate, reproducibly defringed 2488×1728 copy; logical dimensions, scale, grid and portal coordinates are unchanged. `clean_island_fringe.py` limits green-channel correction to partially transparent pixels (alpha 1–239) within three pixels of transparency, with green excess above 20 and green over 80. It does not delete pixels or change alpha, and it leaves opaque pixels unchanged. This conservative choice protects grass, but cannot remove any contamination in opaque edge pixels. It changed 28,985 pixel colors; numerical checks confirm exact alpha and opaque-pixel preservation. The map sprite explicitly requests linear filtering.

The project uses a 1920×1080 reference viewport, `canvas_items` stretch with `expand`, and the mobile renderer. The map texture costs approximately 16.4 MiB uncompressed RGBA before mipmaps or engine overhead; mobile VRAM use depends on import/device settings. No larger texture was substituted: 4× the source width and height would roughly quadruple that cost without guaranteeing new true detail. Current camera can zoom beyond 1:1 texture display, so identical HD sharpness at all zooms and screens cannot be guaranteed.

`verify_island_defringe.py`, existing upscale, transparency, sampled grass and island-integration guards passed; WorldMap passed `gdparse`. These are offline/static checks, not Godot import, rendering, visual edge inspection, mobile performance or gameplay tests. User review is still required before the next task. No claim that every green fringe is gone.
