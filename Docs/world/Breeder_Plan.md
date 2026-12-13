# Breeder — work in progress

> **Current status:** The implementation notes below are chronological; statements in older entries that menu, shop, combat, hatching, or FX are not wired describe earlier stages, not the current state. The breeder, DNA items, battle rewards, reveal, and larva machine are connected. Offline checks are not Godot execution. Gameplay, saves, visual alignment, performance, and balance still require disposable-save testing on PC before merge. Larva purchases and chamber transactions attempt one revisioned save with rollback on failure; a backup-only commit is reported. This is not a filesystem durability or concurrency guarantee.

## Agreed design

One breeder, three map-upgraded building levels. Two distinct owned mutants remain owned, each must reach 100% Breed DNA, and neither can be used for another breeding while busy. Completion awards a gene-compatible larva and sets both parents' DNA to zero. Cancelling awards no larva and deducts DNA in proportion to elapsed breeding time. Winning at mutant level 1–5 grants 100% DNA; higher-level wins earn a normal rate, losses 1–10%. Four consumables add 1%, 10%, 50%, or 100% DNA, capped at 100%. Higher breeder levels increase odds of better rarity. Rates, result selection and duration still need balancing and approval.

The breeder must have a dedicated selection menu with search and filters, visible selected mutants on its two pads, separate animated screen/lamp effects, and tiny human scientists working at the screens. Scientists must remain small and not obscure the mutants or pads. During active breeding, low-opacity nuclear-green bubbles should travel **downwards from each mutant's feet into its own pad** to suggest DNA absorption; effects should not obscure the mutants. All these are future phases, not yet implemented.

## Phase 1 — art and isolated scene

Three approved `_Screens` concepts were used as references for magenta-background edits; the edits are generated approximations and can change details. `prepare_breeder_art.py` extracts the building, including disconnected holes, to three alpha PNGs. Some illumination is baked into the source, especially level 2; later animated light layers cannot switch that baked light off. Blue-background offline previews were inspected for overall silhouettes and openings, but subtle magenta fringes, edge loss and in-game appearance still need review.

`Breeder.tscn` is deliberately not listed in the shop and implements no gameplay. It has a **provisional 3×3 footprint at every level**, three textures and no income or storage; scale, pad positions, occlusion and footprint need in-game visual and placement review. No code for selection, actual breeding, Breed DNA, combat rewards, consumables, progress persistence or effects is present yet. Do not merge this incomplete feature independently; complete remaining phases first. Godot has not been run.

## Phase 2 — isolated Breed DNA rules

`BreedDnaRules.gd` is pure and not connected to combat, saves, inventory or the station. It checks level 1–5 wins (100%), caller-supplied higher-level win gains, caller-supplied loss rolls of 1–10, 0–100 clamping, the four approved item strengths, distinct non-busy 100% parents and proportional cancellation. Cancellation rounds the spent percentage **up** to the next whole percentage point; this means any positive elapsed time costs at least 1%. Cancellation at or after the finish time is rejected in this provisional model so completion/claim is handled instead. These edge policies need user review. It deliberately does not choose a higher-level win gain or random-roll distribution.

The GDScript fixture is written but not run; the offline Python check is a separate reference model and source check, not proof that GDScript executes. Combat rewards should use each mutant's level at battle outcome before XP is applied, if that is confirmed when wired. DNA persistence, exactly-once result handling, larva delivery and failure recovery still require design.

## Phase 3 — isolated transaction model

`BreederTransaction.gd` proposes copy-only start, cancel and complete transitions. It records two distinct 100%-ready parent UIDs, start time, duration and a preselected offspring ID; preselection prevents rerolls on reopening. Cancel returns copies with proportional DNA remaining; completion returns copies resetting both DNA values and adding one `larva:<id>` to inventory. It rejects missing or duplicate parent IDs, busy parents, changed DNA, invalid timestamps, premature completion, unknown outcomes and repeated completion of an empty station. The live caller must validate offspring gene compatibility and rarity policy before start, guard roster mutations while parents are busy, validate/review the state again, and commit station, roster and inventory together. This pure model does not write saves and does not make the existing non-atomic save system atomic. Rollback, crash recovery, concurrent/stale calls, clock changes and exactly-once durable rewards remain unresolved for live integration.

The initial building controller uses these transitions, but its entry points are not exposed through the menu or shop. The GDScript fixture has not been run; the Python check only inspects wiring and tests a separate copy model.

## Phase 4 — Breed DNA item artwork

Four isolated 512×512 PNG item icons and read-only item definitions exist, but they are not granted, sold or usable yet. A magenta-background edit supplies the outer matte; the approved original supplies the artwork, with conservative glass-interior regions restored to avoid keying through the vial. The glass remains an opaque rendering of the original dark glass, not true transparent glass. Blue-background offline previews were inspected; subtle outlines, accidental holes or seam artifacts still require user review at game scale. Future UI must label the percentages clearly; they are not baked into the images.

`BreedDnaItems.gd` is not registered with the live inventory. The dedicated item-use flow must validate item ownership, selected mutant UID, busy state and full DNA, then consume one item and persist both changes safely; avoid the legacy unknown-item fallback. Item acquisition, prices and balance remain undecided.

## Phase 5 — dedicated selection menu foundation

`BreederSelectionMenu.tscn` is an isolated preview: two selectable parent slots, name/UID search, gene and rarity filters, a ready-only filter, and a scrollable text roster showing level, genes and DNA. It refuses duplicate UIDs, busy mutants, incomplete/invalid DNA and selecting one mutant twice. Inputs are copied snapshots, and a `parents_changed` signal reports selection; the breed button is intentionally disabled and the menu is not attached to the world. Active-breed progress, cancellation, DNA item use, actual start and safe live revalidation remain future work.

Only static parsing and a separate Python model were checked; the GDScript fixture and actual UI layout/input/mobile accessibility have not been run.

## Phase 6 — selection portraits

The isolated menu uses the existing identity registry and portrait crop in both selected-parent slots and roster rows. Text includes each UID to distinguish identical copies. Known portraits are cached by canonical identity; unknown or missing artwork has a text-only fallback and is never impersonated by a named mutant. Buttons remain disabled for unavailable mutants and the breeding action remains disabled.

Texture imports, portrait cropping, clipping, visual scale, phone layout and large-roster performance have not been tested in Godot. Portraits are still images in the menu; the full-body mutants on the breeder pads and the scientists/screens/bubbles are later visual phases.

## Phase 7 — isolated offspring candidate rules

The provisional overlap rule considers an existing, explicitly allowed catalog mutant eligible when it shares **at least one gene with either parent**. It may return a parent's catalog type; it does not create a novel procedural mutant. Invalid/missing parent genes fail closed, invalid candidates are skipped, and the caller must supply an approved eligible ID list (including parent types where intended). The current catalog's 49 gene-pair combinations were checked in an independent Python model, not in Godot.

Rarity weights and random numbers are caller-supplied; no rates, outcome, game state or RNG are wired. Empty rarity tiers receive zero effective weight and remaining nonempty tiers are reweighted; the eventual menu must show effective odds for the chosen parents, not misleading nominal odds. One candidate is chosen uniformly within the rolled eligible rarity; implementation must use independent unbiased draws, save the chosen result when the breed starts, and ensure the offspring is larva/hatch compatible. Actual rates, duration, eligible catalog policy and this overlap interpretation remain provisional for approval before integration.

## Phase 8 — ambient animated screens

A separate `BreederScreenActivity.gd` overlay is attached under the station sprite. Each level has approximate quadrilateral screen regions in image coordinates: one central monitor at levels 1 and 2, and two large angled monitors at level 3. A translucent green scan and small changing data lines are interpolated inside each panel, at a capped 20 redraws per second. The sprite's scaling, offset and mirrored orientation are followed; activity hides for placement ghosts. This is ambient monitor animation only, not an indication that breeding is active. Existing screen details and level 2 pad lights are baked into the art and remain static underneath. Scientist and DNA absorption overlays were added in the following work, but the bubbles remain inactive until live breeding is wired.

Pixel/alpha geometry checks do not prove screen boundaries, mirroring, depth ordering, visibility or smoothness in Godot. Inspect all levels, rotations, placement ghosts, zoom and phone performance on PC before accepting the effect.

## Visual work — scientists and DNA absorption

`Breeder_Scientist.png` is generated art keyed from the local rear-facing magenta reference; the character looks away from the viewer towards the console. Level 3 mirrors the left operator toward the left screen and points the right operator toward the right screen. A blue-background preview was checked for overall silhouette; subtle edges need review. `BreederScientistActivity.gd` uses a single connected image that gently leans about its feet near a console, one scientist on levels 1–2 and two on level 3. This is a rigid-sprite suggestion of work, not articulated typing; no hand or body parts were separated. Locations, perspective and layering are approximate.

`BreederAbsorptionFX.gd` places six low-opacity green bubbles at each pad; their screen-space Y increases downwards and they fade into the pad. Effects mirror with the sprite and are hidden on ghosts. They are gated by `is_breeding_active()`, which reads the persisted timer and remains false for ghosts, malformed records, idle stations and completed timers. The station is not yet accessible from the shop or menu. Position the mutants' feet at the emitters during PC review. Alignment, depth, animations, mirroring, particle opacity and performance remain untested in Godot.

## Visual work — two mutant display foundation

`BreederMutantDisplay.gd` can accept two distinct parent snapshots, build their existing idle rigs and position them at the same source-image pad coordinates used by the absorption bubbles. Unknown identities are skipped rather than impersonated; placement ghosts hide the renderer. The building controller resolves the saved parent UIDs into roster snapshots and clears the display when idle; this path is not yet accessible through the shop or menu. Scaling, idle animation bounds, floor contact, depth, rotation, bubble alignment, large creatures and user device performance require Godot visual review. No new mutant animation clips were made; existing idle rigs are reused.

## DNA item transaction foundation

`BreedDnaItemTransaction.gd` proposes a copy-only item use: validate one unique target UID, known item/count, non-busy target and DNA below 100%, then return a capped DNA update and decrement exactly one item. It doesn't consume an item for a full or busy mutant, unknown ID or malformed state. The real controller still must atomically/best-effort persist both returned values, handle save failures, emit UI updates, prevent legacy inventory consumption, and grant the items by a decided acquisition mechanism. The GDScript test is written but not run.

## Initial station state controller — still not playable

The breeder scene now serializes `breeding_state`, validates its shape on restore, retains malformed raw data read-only, tracks the timer, refreshes parent rig snapshots, and gates bubbles while the timer is running. Its initial start/cancel/collect methods pass through the copy-only transaction helper and attempt one save with in-memory rollback if both save writes fail. They are **not connected to a menu, shop, combat or item UI**. The internal start method checks gene compatibility, the current catalog/visual registry and other live stations; `start_breeding` now draws from the effective weighted tiers and persists the chosen result at start, while `preview_breeding_odds` provides the reweighted odds. It is not yet connected to the menu; it must not be exposed until those protections are integrated and tested. SaveManager is not atomic, and reports success when only the backup is written; exactly-once crash recovery, primary/backup divergence, race/stale state and clock changes remain unverified.

Provisional tuning currently encoded (used by the isolated start method, not exposed in the shop): breeder levels 1–3 duration 5 / 15 / 30 minutes; Common/Rare/Epic/Legendary weights 70/25/5/0, 55/30/13/2, 40/35/20/5. These are suggestions for testing, not confirmed balance. Actual effective odds depend on compatible candidate availability and must be shown in the menu.

## Parent-lock integration

`BreederLocks.gd` inspects serialized state for both active and finished-but-unclaimed jobs. `GameManager` combines live breeder records and the last saved snapshot, and fails closed if metadata is malformed. Feed-as-fodder, merging and splicing check these locks before consuming a mutant or charging gold. An empty UID is only blocked if there is a lock or malformed state, preserving behavior in worlds with no breeder. The internal breeder start checks the global list, including snapshots, as well as other live stations. The DNA-item transaction now has a dedicated GameManager path using these busy UIDs, but no item UI/acquisition is connected and combat reward DNA guard is still not wired. Snapshot/live checks may temporarily over-block on stale state rather than allow loss; confirm release after cancellation/claim in disposable-save testing. No Godot fixture was run.

## Breeding completion reveal foundation

`BreederReveal.tscn` is a separate visual-only UI, currently unconnected. It accepts copies of both parents and the **already selected** outcome: parent gene glyphs cycle for 3.4 seconds, settle on the actual outcome genes, the larva appears at 5 seconds, and the mutant portrait appears at 7.2 seconds as a **preview** (the larva still needs hatching). Some eligible outcomes have additional genes not in the two parents, so the UI explicitly labels those as result genes rather than falsely implying all were inherited. Skip jumps to the final result; Done only emits a close signal. No gameplay, RNG, inventory or saving is performed in the screen. Existing gene glyphs, larva icons and registered portraits are reused; missing images fall back to text.

The isolated `collect_breeding` controller now returns copied parent and preselected-outcome data only after its larva claim reports a successful save. The future live UI must launch this reveal only from that successful result and must handle primary/backup save warnings. It must never grant an item from animation, skip or replay; interrupted/reopened reveals must not duplicate rewards. This component has only static/asset checks and an unrun GDScript fixture. Timing, readability, portrait scale, effects, resize/accessibility and claim/reload behavior require Godot PC review.

## DNA item use bridge

`GameManager.use_breed_dna_item` now checks breeder locks, applies the copy-only item transaction, attempts to save roster/inventory together, rolls in-memory changes back if both writes fail, and reports primary-write status. Generic inventory use refuses the `breed_dna_` prefix so the legacy unknown-item gold fallback cannot consume these. No menu invokes this path and no acquisition/pricing has been implemented. Save writes are non-atomic and can succeed with backup only, so this is not a durable exactly-once guarantee. Godot/save/UI tests remain outstanding.

### Further integration work in progress

The selection scene now has an optional station controller for previewing effective
odds, starting, confirming cancellation, collecting, and opening the visual-only
reveal after a successful collection. It must be explicitly attached to a station;
the building inspector and shop do not yet expose it. The gene-cycle now uses a
presentation-only random generator; it cannot affect the persisted offspring.
These paths have only been syntax/static checked, not exercised in Godot. Combat
DNA/XP, item acquisition/use UI, separately animated lamps, robust save behavior,
and end-to-end integration are still incomplete. Do not ship or merge this feature
until those paths and disposable-save runtime tests have been reviewed.

### Additional work in progress

Battle results now propose XP (40 on a win) and Breed DNA (100% for
levels 1–5, provisional 10% for higher-level wins, random 1–10% on losses)
for uniquely owned team members; replays do not award. Breeding parents keep
their DNA unchanged, and loaners/ambiguous UIDs are ignored. A targeted DNA
inventory view and four provisional booster offers (2/10/40/75 gems) have been
wired, and the station has a separate ambient lamp layer. These are static-only
checks: no engine, gameplay, save, rendering, or mobile-layout tests were run.
The existing save manager still permits a backup-only write while a stale valid
primary takes priority at load; no durable exactly-once guarantee is claimed.
The station remains unavailable in the shop/inspector until that and the
remaining end-to-end integration are addressed.

### Current integration status (supersedes earlier isolation notes)

The breeder is now listed in the shop (provisional 600 gold) and opens its
selection/odds/start/cancel/collect menu from the building inspector. The
selected outcome is persisted at start and the cinematic is invoked only after a
successful collect; previews do not grant rewards. The station cannot upgrade
while a job is awaiting cancellation/collection. DNA item purchase/use and
battle rewards are wired as described above. Parent rig positions, scientists,
lamp glow, bubble alignment, screen scans and menu layout remain approximate.

Save copies are now written to verified sibling temporary files and replaced
via rename. A monotonic revision lets loading prefer a newer valid backup after
a primary failure; legacy unnumbered saves are revision zero. These changes
reduce partial-write and stale-primary risks but have **not** been exercised on
Godot or any target filesystem, and do not prove power-loss durability, atomic
cross-file transactions or exactly-once behavior under every crash. A target-PC
disposable-save test is required before considering this complete or merging.
Specifically test both save-copy failures, backup-only save/restart, cancellation
at several elapsed fractions, completion/restart/claim, no duplicate claim,
replay, busy-parent restrictions, DNA purchase/use and visual alignment.
Balance, including duration, odds, prices, high-level DNA and XP, remains
provisional. Existing v1 islands and disabled v1→v2 migration are unchanged.

### Offline audit follow-up

Save loading now rejects incomplete revisioned payloads and, when no usable
copy exists but save or temporary files do, blocks automatic writes and shows a
recovery warning rather than overwriting the files with a new game. A Python
fault model covers 16 combinations of failed staged writes and backup selection;
this is not a test of Godot's rename/flush implementation or power loss.
The DNA item view preserves the selected item and mutant across refresh, shows
item icons, and disables use when the chosen item is out of stock. Battle result
text reports separate XP and DNA recipient counts. All checks remain offline;
target-PC gameplay, UI, save failure and visual tests are still outstanding.

### Approved menu layout work

Generated a separate laboratory background and individual keyed panel, roster
card, filter, DNA bar, secondary/primary button, close and header textures in
`Assets/UI/Breeder/`. The original generated magenta sources remain in
`Concepts/Breeding_UI_Assets/`; the alpha extraction is reproducible via
`Scripts/tools/prepare_breeder_ui_assets.py`. An offline blue-background
composite was inspected and strong magenta spill was checked numerically.

The menu now uses the approved left-roster/right-station arrangement. Search,
gene, rarity, ready-only, min/max level, HP, speed and DNA filters, and sort by
name or descending level/HP/speed/DNA are wired to read-only roster rules.
Each row exposes DNA refill for eligible non-busy mutants via the existing
transaction UI. Station art follows its level; separate existing idle rigs are
shown at two approximate pads. All mutation, lock, save, and outcome selection
remain with the existing controller/station, not the view. Visual positions,
scaling, mobile layout, controls, and alpha edges need PC review; the GDScript
fixtures and UI were not run in Godot.

### Menu and reveal effects

The menu uses bounded procedural ambient particles behind the controls, a faint
roster scan behind its contents, and separate pad-ring/descending-particle effects
on the station preview. The preview continues to use the selected mutants' existing
idle rigs. Pad positions use the same source-image coordinates as the station;
selector labels have been moved below the pad area. The reveal has a separate
subtle sequencing/hatching effect behind its content. These layers ignore input,
use no gameplay RNG, do not award anything, redraw at most 20 times per second,
and stop processing when hidden. This is structural/static validation only:
actual draw order, visual intensity, clipping, PC/mobile performance, asset
alignment, and legibility still require Godot/PC review.

## Disposable-save PC acceptance checklist

The owner requested merging without running Godot. On the target Godot/PC build, use a disposable save and verify:

- Place one Town Hall, then buy/place one breeder; reject a second breeder, invalid locations and cancelled placements without charging. Exercise station upgrade limits and occupied footprints.
- Try insufficient DNA, duplicate parents and locked parents; verify roster filtering, sorting, item refills and odds display. Confirm cancel at zero/mid/near completion spends proportional DNA and awards no larva; finished jobs require collection.
- Win/lose with eligible owned squad members at levels 1–5 and above, with breeding parents, then exercise the four DNA consumables and battle replay guards.
- Start breeding, quit/reload during and after its timer, collect once, and check both parents remain owned at zero DNA and exactly one selected larva appears. Review reveal, skip and replay without changing inventory or outcome.
- Purchase a larva, insert both purchased and bred larvae into chambers, reload mid-hatch and after readiness, collect once into the owned roster; check unavailable/full chambers and upgrades. Repeat after an intentionally induced save failure and backup-only recovery, with copies of disposable saves kept separately.
- Inspect every station level, pad placement and direction, scientist/screen/lamp effects, selection layout, readable text, scroll/filter controls, reveal layering and mobile aspect ratios; assess performance with a large roster.
- Check clock changes and interrupted writes separately; neither this checklist nor the Python reference model establishes crash durability or cross-process concurrency safety. Finalize provisional prices, rates, weights and timings with the owner.

The runtime assets are included in the repository. Source concept images under `Concepts/` are local working materials and are not included in this changeset; the optional image-preparation scripts require those sources.

### Fixed better-offer and rarity reveal follow-up

For jobs started after this update, one gene-compatible, strictly higher-rarity alternative (if one exists) is drawn and saved with the job. At collection, its visible larva and black mutant silhouette are offered for a provisional 50 gems; keeping the original is free. Buying replaces the pending result and saves it together with the gem deduction before collection, so a failed collection leaves the purchased result pending. Old jobs without an offer and outcomes with no higher compatible rarity have no offer. This does not alter the selected result during visual playback.

The reveal labels the rarity Common blue, Rare orange, Epic purple or Legendary red, with distinct decorative bursts. `NEW MUTANT` means no instance of that type is currently owned; it does not track historical ownership, and the larva must still be hatched to own the mutant. All UI, offer behavior, price and effects remain untested in Godot and require PC review.
