# Umbra Abyssal Maw previous presentation (pre-PL9)
Reference snapshots only, taken from the base commit `5ee3357` (`git show HEAD:`) before the native rebuild.
To roll back, restore these files to their `.gd` / `.cpp` names. Do not commit the
restored copies next to the rebuilt ones.

- AttackVFX.gd.txt: no `_is_native_umbra_abyssal_maw` gate. The library and composer layers ran for `attack_umbra` on Umbra.
- AttackVFXComposer.gd.txt: PL9 removed the identity-scoped Umbra branches (`_umbra_charge`, `_umbra_maw_floor`, `_umbra_surge`, `_umbra_maw_front`, `_umbra_impact`, the `_umbra` flag) and their calls. The Umbra sheet has no other attack motion, and `attack_umbra` is the only motion with `umbra_abyssal_maw`, so the branches could no longer run once the native gate skips that motion. The gene-level Umbra code for the other sheets (CrowReactor, DreadCavalier, SkeletonKing, AbyssalDiver, Gravebound, EmberSerpent) is kept.
- CombatImpactMapping.gd.txt: gene Umbra mapped to style 6 (kept; a `vfx_style` guard now covers `umbra_abyssal_maw` only).
- CombatProjectileMapping.gd.txt: identity Umbra with `umbra_abyssal_maw` mapped to projectile style 6 (now returns -1).
- CombatAreaMapping.gd.txt: identity Umbra ranged with `umbra_abyssal_maw` mapped to area style 6 (now returns -1).
- NativeGameRequirement.gd.txt, register_types.cpp.txt: the matching reference set before PL9.
- test_combat_projectile_library.gd.txt, test_combat_contact_library.gd.txt: reference only; the Umbra cases that expected library output are removed, and guard checks are added.
