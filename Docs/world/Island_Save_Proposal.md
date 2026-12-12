# Island save migration: dry-run proposal only

`IslandSaveProposal.gd` can make a deterministic, non-mutating first-fit
proposal from supplied building records and separately supplied island grids.
It returns record indices and proposed island-local coordinates; it never loads,
modifies or saves buildings. It rejects invalid layout, missing/non-integral
coordinates or footprint sizes, and missing building identity. It tries larger
footprints first. If any record cannot be assigned, the result is incomplete
and contains **no partial proposal**, with issues by original record index.
A first-fit failure does not prove another packing is impossible.

This does not preserve each building's old position: a proposal is a suggested
relocation that must be shown to and explicitly approved by the player before
any future migration. No migration, approval UI, backup or save write exists
here. Real layout capacity and exact grid calibration remain unverified.
The algorithm does not validate resource paths, detect every corrupt/duplicate
legacy record, verify overlapping *old* footprints, reserve future upgrade
space, or plan around irregular island masks. All of those need handling before
this can support a real migration. Legacy records without footprint sizes are
reported, not guessed. Proposals must be invalidated if the save or layout
changes and must preserve every original record, level and extra save field.

The current save format stores global grid coordinates and `SaveManager` takes
live-world snapshots before writing. Switching scenes before a transactional,
recoverable migration would risk overwriting the original snapshot. Keep the
current world active until a backup, recovery plan, player approval and tests
against real copied saves are implemented.

`test_island_save_proposal.gd` is an isolated manual Godot test and has not
been executed. Parser and static checks do not prove runtime or save safety.
