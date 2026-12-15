# Mecha Reactor Breaker previous presentation (pre-PL8)
Reference snapshots only, taken from the base commit `188b614` (`git show HEAD:`) before the native rebuild.
To roll back, restore these files to their `.gd` / `.cpp` names. Do not commit the
restored copies next to the rebuilt ones.

- AttackVFX.gd.txt: no `_is_native_mecha_reactor_breaker` gate. The library and composer layers ran for `attack_mecha` on Mecha.
- AttackVFXComposer.gd.txt: PL8 removed only the style-gated Reactor Breaker launch (`_mecha_breaker_launch`) and contact burst (`_mecha_breaker_impact`) and their calls. Those ran only for `vfx_style == "mecha_reactor_breaker"`, which the native gate now skips. The identity-scoped Mecha charge, drive and impact stay live. The legacy `attack` motion on the Mecha sheet still uses the charge, and Diver and SkeletonKing still use `_mecha_drive` and `_mecha_impact`.
- CombatImpactMapping.gd.txt: Mecha gene mapped to style 7 (kept; a `vfx_style` guard now covers `mecha_reactor_breaker` only).
- CombatMeleeMapping.gd.txt: identity Mecha with `mecha_reactor_breaker` mapped to melee style 7 (now returns -1 for that attack only).
- CombatProjectileMapping.gd.txt: unchanged by PL8 (the `mecha_plasma` library guard is kept).
- NativeGameRequirement.gd.txt, register_types.cpp.txt: the matching reference set before PL8.
- test_combat_projectile_library.gd.txt: reference only; PL8 adds no new case there.
