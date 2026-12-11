# Gene combat migration

`Data/gene_matchups.json` is our original seven-gene chart. From the selected
attack's gene, the next gene on the chart is +50% and the second is +25%;
the previous is -50% and second previous is -25%. Same gene and the remaining
two genes are neutral. Reverse matchups are opposite percentage changes, not
reciprocal multipliers. The first gene of the target is the only defender gene
used. Unknown genes are neutral, and later genes never replace an invalid first.

The battle scene now offers each catalog-authored attack as a named button,
shows its matchup strengths/weaknesses, and opens a chart from Gene Radar.
Choosing an attack then an enemy drives that move's existing choreography;
health is committed at impact, with the HUD hidden and a slight camera zoom.
The scene's battle controls no longer use Strike/Special or a mana gauge, and
battle damage no longer uses mana or defense. The retained fields and legacy
signals are for compatibility, not a new resource or gear system.

All 16 currently authored mutants have rarity-matched move sets. Nine catalog
entries have no authored moves and use one explicitly generic fallback so that
legacy battles remain playable; they do not yet satisfy the rarity move counts.
Until per-attack damage is authored, each move uses the fighter's existing
attack stat. No new XP, equipment, attack balance or ability status effects are
invented here. The nine fallback sets and per-attack damage need future work.

Static checks cover chart invariants, catalog counts and source wiring. Existing
older tests that assert Strike/Special or mana rules describe the prior system
and must be revised. Godot runtime, combat/auto turns, impact timing, the radar,
small-screen layout, animations and victory/defeat need PC verification.
