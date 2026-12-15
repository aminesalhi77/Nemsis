# Backup: attack VFX before the seven replacements

This directory stores text snapshots of the old composer, library mappings,
and the seven associated motion files. These files are backups, not active game
scripts or Godot resources. The animations, character rigs, weapon trails and
combat rules were not replaced by the VFX change.

The original presentation code and mappings also remain in their regular
`Scripts/Mutants/` files. The active override is the exact identity-and-motion
entry in `Scripts/Mutants/CombatVFXReplacements.gd`: removing a specific entry
lets `AttackVFX.gd` use the old composer and library mappings for that attack
again. Do not overwrite the entire current codebase with this snapshot: that
could discard unrelated later work. Restore selectively and verify in Godot.

| Mutant | Motion | Former library studies restored by removing override |
|---|---|---|
| Gravebound | attack_umbra | projectile 20; impact 30 |
| Crystalline Sovereign | attack_prism | melee 03 |
| Aqua | attack_aqua | projectile 12; impact 22; area 32 |
| Crow Reactor | attack_mecha | projectile 18 and original green discharge |
| Terra | attack_terra | earth impact and existing ground-wave presentation |
| Abyssal Diver | attack_aqua | water impact and original Pressure Jet |
| Skeleton King | attack_terra | earth impact and original Crownfall |

These are backup sources, not currently playing effects. No in-game selector
has been added. Restoration and the replacements both need PC/Godot testing.
