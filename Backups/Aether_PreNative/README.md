# Aether Celestial Gale previous presentation (pre-PL7)
Reference snapshots only, taken from the base commit `044a466` (`git show HEAD:`) before the native rebuild.
To roll back, restore these files to their `.gd` / `.cpp` names. Do not commit the
restored copies next to the rebuilt ones.

- AttackVFX.gd.txt: no `_is_native_aether_celestial_gale` gate. The library and composer layers ran for `attack_aether` on Aether.
- AttackVFXComposer.gd.txt: PL7 removed only the style-gated Celestial Gale floor (`_aether_gale_floor`) and stars (`_aether_gale_stars`) and their calls. Those ran only for `attack_aether`, which the native gate now skips. The identity-scoped Aether charge, gale band and impact stay live. The legacy inline `attack` motion on the Aether sheet still uses them, and so do the gene-level Aether paths (DreadCavalier, EmberSerpent, CrystallineSovereign, WolfskinWarden, RiftBellower).
- CombatImpactMapping.gd.txt: Aether gene mapped to style 5 (kept; a `vfx_style` guard now covers `aether_celestial_gale` only).
- CombatProjectileMapping.gd.txt: `aether_celestial_gale` mapped to style 5 for identity Aether.
- NativeGameRequirement.gd.txt, register_types.cpp.txt: the matching reference set before PL7.
- test_combat_projectile_library.gd.txt: includes the Aether case that the library now skips.
