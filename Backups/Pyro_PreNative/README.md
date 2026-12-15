# Pyro Cinder Cast previous presentation (pre-PL6)
Reference snapshots only, taken from the base commit `728d2fe` (`git show HEAD:`) before the native rebuild.
To roll back, restore these files to their `.gd` / `.cpp` names. Do not commit the
restored copies next to the rebuilt ones.

- AttackVFX.gd.txt: no `_is_native_pyro_cinder_cast` gate. The library and composer layers ran for `attack_pyro` on Pyro.
- AttackVFXComposer.gd.txt: the identity-scoped Pyro floor (`_pyro_cinder_floor`) and front (`_pyro_cinder_front`) branches. The gene-level Pyro charge, flame and impact stay (EmberSerpent, CrowReactor and DreadCavalier use them).
- CombatImpactMapping.gd.txt: Pyro gene mapped to style 0 (kept; a `vfx_style` guard now covers this attack only).
- CombatProjectileMapping.gd.txt: `pyro_cinder_cast` mapped to style 0 for identity Pyro.
- NativeGameRequirement.gd.txt, register_types.cpp.txt: the matching reference set before PL6.
- test_combat_projectile_library.gd.txt: includes the Pyro case that the library now skips.
