# Retired mutants, fallback and attack performance

The nine obsolete sprite-sheet catalog records were removed from both shipped
catalogs. Retired IDs are excluded from arena draft, saved squad selection,
enemy pools and old replay rosters. Unknown future identities still retain the
neutral fallback: removing a specific retired set does not remove this safety
mechanism.

Old owned dictionary entries for the nine are kept in memory and on save; they
are not silently remapped or deleted. Legacy string entries are represented as
a dictionary retaining `legacy_save_value`. They are unavailable for squad
selection. If fewer than three eligible owned fighters remain, the squad UI
says loaners fill empty slots; arena fills those slots with temporary non-boss
catalog combatants without granting them to inventory. Saved replay entries
for retired IDs are filtered and filled, so old replays are not exact replays
of their original lineup. A PC test must verify real save load, squad selection,
loaner battle, result/restart, and that ownership and resources remain intact.

The legacy fallback previously treated an empty animation name as idle, then
tried to sample it as an authored attack. The dispatch now requires a non-empty
motion name before calling the director. This addresses a plausible cause of
the reported stuck HUD but is not a runtime-confirmed diagnosis. Check both
sides, missing/unknown fallback attacks, contact damage exactly once, HUD
restoration, defeat and battle conclusion on PC.

Attack pose, movement and contact still advance on every frame; cosmetic VFX
composition is limited to 30 updates per second during normal director playback,
with updates forced on release, impact and completion. Explicit `sample`/seek
continues to refresh effects by default. Weapon sweep subdivisions fell from 22
to 12, reducing socket interpolation and draw work. These are estimated workload
reductions, not measured frame-rate gains. They may look less smooth on some
hardware; test motion, trails, colored lighting and FPS in a real battle. No
Godot engine or screenshots were run here.
