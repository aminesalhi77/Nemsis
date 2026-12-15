# Terra Faultline Slam previous presentation (pre-PL4)
Reference snapshots only, taken from the PR #163 base (bb8adcd) before the native rebuild.
To roll back, restore these files to their `.gd` / `.cpp` names. Do not commit the
restored copies next to the rebuilt ones.

- AttackVFX.gd.txt: library and composer layers ran for `attack_terra` on Terra, using the
  `Terra:attack_terra` replacement (projectile style 4, impact style 4).
- AttackVFXComposer.gd.txt: Terra's `_terra_faultline`, `_terra_slam_teeth` and `_terra_impact`
  (the ground-wave extras and the impact). These never ran for Faultline Slam because the
  replacement skipped the composer.
- CombatVFXReplacements.gd.txt: contains `"Terra:attack_terra": {"projectile": 4, "impact": 4}`.
- CombatAreaMapping.gd.txt: Terra ground_wave `terra_faultline_slam` mapped to style 4.
- CombatImpactMapping.gd.txt: Terra gene mapped to style 4 (kept; a guard now covers this attack).
- CombatProjectileMapping.gd.txt, NativeGameRequirement.gd.txt, register_types.cpp.txt: unchanged
  for Terra in PL4, kept here as the matching reference set.
