# Prism Spectrum Fracture previous presentation (pre-PL3)
Reference snapshots only, taken from `main` at 36c48d7 before the native rebuild.
To roll back, restore these files to their `.gd` / `.cpp` names. Do not commit the
restored copies next to the rebuilt ones.

- AttackVFX.gd.txt: library and composer layers ran for `attack_prism`.
- AttackVFXComposer.gd.txt: Prism charge, beam, shards, floor, and impact code.
- CombatAreaMapping.gd.txt, CombatProjectileMapping.gd.txt, CombatImpactMapping.gd.txt:
  mapped Prism to library style 8. The rebuilt versions return -1 with a comment.
- NativeGameRequirement.gd.txt: probe without the Prism native class.
- register_types.cpp.txt: campaign FX registration without NemsisPrismSpectrumFracture.
