# Aqua Tidal Surge previous presentation (pre-PL5)
Reference snapshots only, taken from the base commit `36c48d7` (`git show HEAD:`) before the native rebuild.
To roll back, restore these files to their `.gd` / `.cpp` names. Do not commit the
restored copies next to the rebuilt ones.

- AttackVFX.gd.txt: the library and composer layers ran for `attack_aqua` on Aqua
  (`Aqua:attack_aqua` replacement: projectile 3, impact 2, extra projectile 1, extra
  impact 1, extra area 1).
- AttackVFXComposer.gd.txt: the identity-scoped Aqua floor (`_aqua_tidal_floor`) and crest
  (`_aqua_tidal_crest`) branches, plus the gene-level Aqua charge, surge and impact
  (still used by AbyssalDiver through `_diver_*`).
- CombatVFXReplacements.gd.txt: contains `"Aqua:attack_aqua": {"projectile": 3, "impact": 2, "extra_projectile": 1, "extra_impact": 1, "extra_area": 1}`.
- CombatAreaMapping.gd.txt: Aqua ranged `aqua_tidal_surge` mapped to style 1.
- CombatProjectileMapping.gd.txt: Aqua `aqua_tidal_surge` mapped to style 1.
- CombatImpactMapping.gd.txt: Aqua gene mapped to style 1 (kept; a `vfx_style` guard now covers this attack only).
- NativeGameRequirement.gd.txt, register_types.cpp.txt: the matching reference set before PL5.
