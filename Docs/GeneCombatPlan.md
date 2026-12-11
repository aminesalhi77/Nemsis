# Gene combat redesign — part 1: matchup rules

This is **not yet connected to live combat**. Current Strike/Special and mana
rules remain in place until the turn and presentation migration is complete.
The seven existing genes form an original, symmetric matchup cycle in
`Data/gene_matchups.json`. For each attacking gene, the next gene is +50%, the
second next is +25%, the previous is -50%, and the second previous is -25%;
the other two and the same gene are neutral. Reverse matchups are exact opposite
percentage changes, not reciprocal multipliers. Unknown or missing genes are
neutral rather than borrowing another gene.

Use the **chosen attack's gene** against the **first gene** of the defender;
never combine or skip the defender's later genes. Base damage is multiplied
once, rounded to the nearest integer and clamped to zero or above. The chart
is provisional game balance, not copied from another game. It is one data
source for later battle calculations, attack-button matchups and radar.

Follow-up work: migrate authored attacks and per-attack damage for every
playable fighter; make the turn manager use attack IDs and first defender genes;
remove mana/special/defense rules and interfaces; build named attack buttons,
manual targeting and radar; connect movement, camera, input locking and damage
at impact; then address XP and the future gear slot. Preserve saved identities,
existing animations, and enemy/auto behavior. Godot runtime and device layout
still require user review; do not represent this part as completed combat.

## Part 2: catalog adapter

`GeneCombatRoster` exposes named attacks by stable mutant ID, validates the
rarity count, resolves the first gene, and previews a selected attack against a
defender's first gene. The existing attack stat is the provisional base only
when no attack-specific damage is authored; this is not final balance. Missing
attack data is reported instead of fabricating moves. The current combat scene
has not yet switched over; do not confuse this adapter with a completed combat
migration. Some catalog mutants still need authored attacks before use here.
