# Island migration draft: copy-only and approval gated

`IslandMigrationDraft.gd` captures deep copies of the records and layout used
for the dry-run proposal. Preparing a candidate copy requires explicit
approval, unchanged records and layout, and an intact complete recomputed
proposal. It copies all original building records and updates only their
proposed island ID and local coordinates; levels, footprints, income, timers,
and unknown fields remain in the copied dictionaries. It performs no file
access, save writes, scene changes, or building moves.

The `approved` boolean is a future integration contract, **not an approval UI**
or evidence of user consent. No real migration can happen yet. A production
flow still needs a readable proposal and explicit confirmation, validated scene
resources and current save version, collision/legacy checks, sufficient space,
future upgrade handling, a recovery backup that autosave cannot overwrite,
transactional file writes, and failure rollback. The runtime must understand
and serialize island IDs. Review real copied saves before enabling it.

`test_island_migration_draft.gd` is a manual isolated test; it was not run.
Parser and static checks do not prove engine behavior or real save safety.
