# Arena I implementation status

Arena I is connected as a **work-in-progress** through the Battle chooser. Its map has sequential unlocked and completed states, encounter previews, and a squad selection entry. The 100 encounters, boss multipliers, first-clear rewards and repeat rewards are provisional and need balancing. The standalone `Scenes/UI/ArenaIMapPreview.tscn` remains preview-only unless configured by Main.

## Implementation

- `ArenaICatalog.gd` validates 100 encounter entries, identities, wave sizes, boss schedule and supported reward types. The catalog has 100 distinct compositions and bosses at every fifth level.
- `ArenaIEncounter.gd` drafts catalog enemies at the recommended level. Bosses have one of three telegraphed campaign-only passives: Second Wind, Rekindle or Fury. They also use increased stats and larger presentation; boss-specific AI and individual move sets are not yet implemented.
- The campaign squad selector permits one to three available owned mutants without arena loaners, excludes breeding mutants, and fails closed if breeding status is unreadable. Classic Arena keeps its existing selector rules. `ArenaIAttempt.gd` revalidates uniquely owned, non-busy squad members, coordinates waves, rejects stale wave signals and reuses combat-stat resources. Health, combat status and other in-battle state carry forward; defeated allies do not return. A retreat or discarded attempt grants nothing.
- The campaign-only combat adapter accepts 1–3 allies and 2–3 enemies and exits before all ordinary arena reward paths. Normal arena battles retain their 3v3 draft and rewards.
- On a final victory, the attempt proposes first-clear rewards or smaller repeat gold. The result screen lists the saved reward types, with XP described as subject to the level cap; retrying a failed save uses the same summary. Progress, gold, inventory and roster are written in one `SaveManager.save_game()` revision. Staged-save failure restores the previous in-memory values and offers a retry. One successfully staged copy counts as a commit even if the mirror fails, matching save recovery semantics. A completed attempt is claimable only once; attempts are not persisted or resumed after a restart. Malformed saved campaign progress is preserved and blocks campaign battles rather than being silently reset.
- Rewardable types currently include gold, squad XP, known breed DNA items, catalog-backed larvae and level-one Gold Mines or Gold Vaults via the existing building-inventory placement flow. Town Hall and building limits still apply. Repeats currently award gold only. First-clear and repeat values are not balance tested.
- `Tests/Campaign/ArenaIFoundationTest.gd` contains isolated checks of the wave lifecycle, reward proposals and encounter draft. No Godot tests have been executed in this environment.

## Remaining work and verification

1. Test navigation, layout, combat, wave transitions, retreat, status effects, loading old saves and all reward types in Godot on disposable saves. Test a failed staged save and failed mirror, duplicate/stale results and app interruption around a claim.
2. Refine artwork, road, camera, level and result presentation; check scaling and touch input at all supported resolutions. The current map and result screen are functional drafts, not final visual approval.
3. Playtest and balance boss passives, levels, repeat payouts, enemy stats and first-clear rewards. Consider individual boss AI and move sets only after the existing combat behavior has been verified. Validate awarded building placement and Town Hall limits in-game.
4. Verify all 100 levels, unsupported/malformed state handling, save rollback, squad breeding locks and ordinary arena regressions. Static parsing and offline data checks cannot replace runtime verification.
