# Inventory building storage — implementation in progress

The Store action, separate instance records and placement controller are implemented on the branch but remain **unverified in Godot**. They must be tested with a disposable save before considering this complete. The save controller rechecks state immediately before mutation.

## Required invariants

- A unique stored entry contains a complete serialized building record, including its level, footprint, rotation, contents and subtype metadata. Stored instances must not be collapsed into counts; two copies can have different levels or contents.
- Town Hall, breeder and larva machine are never storable. A builder hut requires an idle builder; storing it subtracts one builder, restoring it adds one back, and failed saves restore the old count. Habitats are storable only when all four validated assignment slots are empty and habitat identity is readable. Upgrading buildings cannot be stored. Do not modify ambiguous old saves.
- Stored and placed ownership must count together for construction limits, including the shared habitat pool, so storage does not create extra purchase capacity. Returning a stored building must not be charged as a purchase or blocked simply because it already counts toward the cap.
- Store: verify current scene identity and every occupied footprint cell; construct independent proposed placed/stored arrays. Persist both together while the building is excluded from the live save snapshot. On total save failure restore its previous ghost/visibility state, snapshot and all storage data; do not free or release occupancy. Only after a successful commit free the building and release occupancy. Preserve mirror-write warnings.
- Place: preview a ghost without consuming the stored entry. Cancel, invalid footprint, scene-load failure and blocked saves must leave the entry intact. Before final commit revalidate identity, saved metadata, footprint for the current map, collisions and save safety. Commit placed/stored state together; on failure restore the ghost and record. Do not trigger paid-purchase paths, duplicate path placement, or unrelated tutorial/quest rewards.
- Block concurrent world migration and operations while making the transfer. Stored buildings should not generate income, contribute active capacity, or occupy map cells. Preserve their saved stored gold. Protect against stale or duplicate entry IDs and malformed records; preserve unknown raw data rather than discarding it.
- Inventory actions need clear empty/error states and must not use legacy unknown-consumable handling. A placed building's action dock should explain why storage is disabled.

## Verification before enabling

Static checks and offline simulations cannot prove engine behavior. With a disposable backed-up save on the user's PC, test occupied/empty habitats, blocked buildings, duplicate instances at different levels, decorations and paths, successful storage/reload/place, cancelling, invalid cells, out-of-space, purchase caps, scene changes, autosave, forced save failure and recovery from either copy. Review v1 and v2 maps independently; never migrate a save as a side effect.
