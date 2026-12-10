# Per-mutant presentation integration

**Latest:** [PLAYABLE_MUTANTS.md](PLAYABLE_MUTANTS.md) adds three random regal
Sovereign personality clips and the native, owned-instance pre-battle Select
Squad menu with filters/sorting and original generated UI plates. The approved
six attacks and gameplay rules are preserved.

For current attack motion/VFX/battle controls and test results, see
**[ATTACK_CHOREOGRAPHY.md](ATTACK_CHOREOGRAPHY.md)**. The initial four restrained
motion studies have been replaced; they are no longer the current attack design.

## Identity and catalog

- **Cheester, mutant_011:** added to authoritative `Data/mutants.json`, not only
  the fallback catalog. **Rare, Mecha + Terra**. Base HP/ATK/DEF/SPD, primary Mecha
  element and Melee classification remain unchanged. Existing Rare scaling applies.
- **Crystalline Sovereign, mutant_063:** reuses the existing Legendary identity,
  not a duplicate/new mutant. **Prism + Umbra + Aether + Terra**. Original base
  stats, primary Prism element and legacy attack classification remain unchanged.
- `MutantVisuals.gd` resolves immutable IDs before stale global-prototype prefixes.
  Combat, roster avatars, detail, VS and combat portraits use each mutant's rig,
  motion, keyed master and portrait crop. Reused animators actually free/rebuild
  their rig and update master, identity and native facing.
- Unknown/unconverted/hybrid identities get an **explicit neutral silhouette**,
  not another named mutant. The rest of the catalog has not been individually rigged.
- Source `Dragon_Base.png` is a **generated full-body reconstruction** of the
  cropped main-menu swordsman, not exact extraction or an approved likeness. It
  includes his held sword and no invented wings. The rejected empty-handed/winged
  source is excluded. Current rig has 21 painted parts including hand-parented sword
  and articulated lower jaw. Small seam/under-armor support is not unlimited hidden
  anatomy or a multi-angle mesh.

## Save and progression preservation

The earlier integration adds only a narrow identity-metadata migration for the two
reviewed base templates: rarity, genes and attack contracts. It preserves UID,
template ID, trained HP/ATK/DEF/SPD, level, XP, tier, primary element, inventory,
currency and placed-building data. Tier-2 generated identities are excluded from
that metadata sync. Save format/writer remain unchanged. This attack pass does not
change the migration or progression logic.

Ownership is not bypassed or automatically granted. These mutants use their own
presentation in battle if owned and selected for the team. The gene move selector
now chooses the corresponding authored animation/delivery, while the existing
Strike/Special rules and primary-element damage math remain in place. See the
attack document for that important boundary.

## Personality and defeat

Cheester keeps his approved muscle-showing flex. Sovereign has his own regal
head-rise/tail personality gesture. Flex means mutant personality generally, not
mandatory muscle posing. Combat can interrupt it.

Defeat retains pain and fracture, then major pieces converge into a compact
pile near the feet. Centers settle within ±14% of master width; lift arcs are
1.5–3.5% of height and bounce 0.3–0.9%. This is a center bound, not a claim that the
full painted length of a sword/tail fits in 14%. Tiny crumbs/sparks may scatter.
The result barrier waits for settling. No new physics bodies, damage, stun or
status rules are introduced by fragment presentation.

## Standing arena presentation requirements

Latest user direction: **stronger visibly animated base idles** and **larger
mutants at the actual arena camera scale**. Apply these to current and future
mutant authoring: breathing/weight shift/head/shoulder and secondary item/tail
motion must read without waiting for a flex. Do not substitute whole-sprite bob,
slide planted feet, detach items, stretch anatomy or alter approved attack poses,
contacts/VFX and compact defeat. Preserve Cheester's flex and Sovereign's regal
personality clips; improve the underlying idle independently.

Measure visible silhouette bounds, not canvas dimensions. Validate in graphical
Godot at final arena size; headless/PNG checks are not animation or visual signoff.

The new **independent skeletal referee**, continuous environment, MGG-inspired but
original character-first layout, proposed scale targets, event-driven animation
priorities and approval stages are specified in
[ARENA_REFEREE_DESIGN_PLAN.md](ARENA_REFEREE_DESIGN_PLAN.md).
The first independent referee rig/watch-idle milestone is now implemented: see
[REFEREE_RIG.md](REFEREE_RIG.md) and open `Scenes/Dev/RefereeStudio.tscn` with F6.
Battle reactions, live arena integration and stronger mutant idles are still future
stages. No new graphical signoff is claimed.

## Authoring contracts

- Only Nemsis genes: **Pyro, Aqua, Terra, Aether, Umbra, Mecha, Prism**.
- Required counts: Common 1, Rare 2, Epic 3, Legendary 4. Full gene sets for the
  remaining legacy entries have not been authored in this phase.
- Each named attack belongs to its specific gene; not random variants.
- Any held sword/item must be used in at least one attack. Match delivery to
  equipment, anatomy and gene: weapon contact, ranged breath/projectiles, leaps,
  flight for appropriate creatures, burrow/crawl—not universal walk-and-punch.
- Coordinate target reaction with actual weapon/effect arrival. Preserve unrelated
  costs, predicates, saves, occupancy, primary-element math and combat rules.

## Review / reproduction

Open `Scenes/Dev/SovereignStudio.tscn` or `Scenes/Dev/CheesterStudio.tscn` in Godot
4.7.x and press F6. Both now use the real battle attack director against a rehearsal
opponent, with named gene buttons, VFX on/off, bones, facing, speed, pause and scrub.
Written feedback is sufficient; no recording or ZIP is required.

See `ATTACK_CHOREOGRAPHY.md` for rebuild commands, all four Godot test suites,
scope guards, known baseline HUD-check failures and evidence limitations.
**Headless engine tests and offline silhouette/pose checks are not graphical
approval.** Source likeness, moving seams and VFX still need actual graphical review.
Future exports must include JSON data (`*.json`); no export preset exists yet.
