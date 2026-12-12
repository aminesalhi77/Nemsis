# 01 — Existing map: resolution and green fringe

**Status:** not started. **Depends on:** none. **Review gate:** user reviews the result before step 02.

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
