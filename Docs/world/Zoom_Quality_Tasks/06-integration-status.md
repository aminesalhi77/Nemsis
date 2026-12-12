# 06 — Integration status and remaining blockers

## Current status — candidate wired for user review

At the user's explicit request, the cleaned 4096px composite is now the default visual for the floating-island world. The existing layout, building coordinates, portal position, save format and migration flow were not changed by the art switch. The sprite applies the inverse of the provisional rounded alignment transform, mapping candidate pixels back onto existing world coordinates. This is only a mathematical mapping: the 39 color-warning cells, portal overlap, apparent building positions, edges and joins still require visual review and can be wrong. The old island image remains available by disabling `use_high_detail_islands` on the world map node; that setting does not migrate saves.

This is one full composite assembled from detail sections, not the isolated runtime tile streamer. The 4096 RGBA texture needs roughly 64 MiB uncompressed before mipmaps, GPU duplication and other overhead; performance and import/export are unknown. The upscale is estimated detail, not genuinely lossless zoom. The user must back up saves, test with disposable data and review on PC/mobile. Legacy grounded saves still follow their existing migration path; no automatic migration is added. The old backup error has not been reproduced or confirmed fixed. `gdparse`, static integration guards, numerical affine/grid roundtrip and offline image checks passed; Godot was not run.

## Earlier status (before candidate wiring)


The selected dark fantasy space plate is wired to the floating-island scene, with the existing drifting star fields and three animated ships plus the additional code-driven dust and occasional shooting star. This change only affects the background instantiated by `_setup_floating_islands`; the grounded map, island art, grid, building coordinates, portal and saves are not modified. Backdrop defaults remain unchanged for other callers. Syntax and static wiring/coverage checks passed; actual engine behavior, frame rate and appearance remain unverified.

**At that time, the new island art was not integrated.** Its estimated-detail 4096px draft has an unapproved alpha mask, uncertain green/dark fringe and unresolved alignment warnings: The current rounded review transform flags 39 existing tile cells whose samples the offline grass proxy could not confidently identify. Those warnings are not proof of invalid placements, but neither are they safe to dismiss without visual calibration. The current 2048px source, or its upscaled 4096px composite, does not provide truly lossless or infinite zoom. An isolated tile-streaming preview exists, but it has no Godot runtime or memory measurements and is not integrated into the live world. No Godot, real-save, mobile or visual tests were performed.

For review of the now-integrated candidate, inspect and refine the mask and joins at zoom against contrasting backgrounds; calibrate portal and every existing grid/footprint including flagged cells; preserve old save coordinates or explicitly design and approve a backup-safe migration; establish a realistic quality/performance budget; and test on the user's PC/mobile with backups. Do not mark the full feature complete or merge as if these items were done. The live art remains an unapproved candidate.


## Offline integration review — 2026-12-08

Seventeen offline checks passed: candidate provenance and composite/alpha, cleaned-edge invariants, alpha-aware reduction, alignment review and isolation, edge controls, tile contents and fallback model, fantasy-space/background wiring, island integration, grid, placement policy, migration draft and world adapter. `gdparse` also parsed the alignment review, tiled renderer, fantasy-space scripts and `WorldMap.gd`. These are static, pixel or model checks, **not Godot execution**. They do not prove valid engine semantics, import/export, rendered quality, interactions, frame rate, memory or save safety.

### Earlier review gates (still required before final approval)

1. Back up saves before opening/running the project: scene autoloads may touch them. Review the existing space effects on PC and check performance on target devices.
2. In `ZoomAlignmentReview.tscn`, compare edge drafts with E across B backgrounds, with G hiding the grid. Check stone, portal, grass, cliffs and joins at normal and close zoom. Green/cyan halos or damaged foliage remain possible.
3. Compare old and candidate art with O; inspect the 39 flagged cells and unflagged areas, portal and full building footprints. Candidate color warnings do not certify any cell. The preview does not load real buildings or saves.
4. Inspect seams and quality in the isolated tiled preview and measure import, actual frame pacing and memory on PC and mobile. The existing preview tiles use the original alpha draft, not the cleaned draft; do not assume its results apply to newly generated tiles.
5. Resolve and test the earlier verified-backup/migration failure with safe disposable copies and backups. No real-save migration has been validated; resetting a disposable save did not fix that failure. Design any coordinate or migration change explicitly and seek review before use.
6. Test placement, upgrades, reloads, portal and rollback before final approval. Do not equate upscaling with lossless or infinite zoom.

That offline review itself activated no candidate art, placement changes or migration; candidate art was wired subsequently as described above. The existing selected background is already wired to the floating world but still awaits visual approval. A successful offline check is not approval of the final visual result.

## Post-wiring offline check

Eighteen integration, art, grid, placement, background, backup and review scripts passed on the wired version. These checks cover their individual static/numerical assertions, not playable Godot behavior. `audit_island_camera_coverage.py` maps all candidate pixels with alpha greater than 32 back to old art coordinates: 12 of 6,444,645 lie outside the old 1244×864 art bounds. The image also has 12 nonzero-alpha pixels on its bottom texture edge (none on the other three edges). These may be minor fragments or clipped content; neither the numeric count nor the camera bounds prove the rendered result is clean. Low-alpha pixels are excluded from the first count. Review the bottom edge and camera reach in Godot before approval. No camera limits, layout or save records were changed by this audit.

## Final offline pass

32 focused offline/static/model scripts passed, and `gdparse` parsed all 10 GDScript files changed on the branch. This is not a Godot engine test. The synthetic backup roundtrip test has not run; the previous migration-backup failure remains unconfirmed and real saves must not be migrated without backup and disposable-save testing. The high-detail composite is active on floating worlds, not streamed as runtime tiles. The candidate, portal alignment, 39 warning cells, joins, edges, actual placements, interaction, import/export and PC/mobile performance still require user testing. The old art can be selected with `use_high_detail_islands = false` on the WorldMap node. No automatic save reset or new migration was performed.
