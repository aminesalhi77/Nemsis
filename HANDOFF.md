## Published review scope (user requested all current work)

All current referee, arena/layout, UI asset and documentation changes are included
for testing on `arena/6b31899f-nemsis` / draft PR38. No merge requested.
F6 `Scenes/Dev/RefereeStudio.tscn` reviews the NEW skeleton; F5 reviews the current
live arena/layout and existing squad UI work. The new hall painting at
`references/arena-continuous-hall-concept.png` is reference-only, not integrated.
The new referee is not yet wired into combat. Graphical review remains pending.
All eight runtime suites pass (497 assertions); current five presentation/referee
guards pass. Historical VFX-only guard targets an obsolete baseline and fails on
already approved Sovereign motion; it is unchanged. No rules/save changes added.

## Current: skeletal referee FIRST MILESTONE implemented, visual review pending

User authorized starting in Godot after approving `refree.png`. Implemented the
first gate only; no new live arena integration or event adapter yet. PR38 remains
parked/draft and must not be merged by this step. Prior unpushed squad/arena edits
remain preserved in the workspace, not newly extended in this task.

- F6 `Scenes/Dev/RefereeStudio.tscn`; reusable `Scenes/Characters/Referee.tscn`.
- Native independent `Scripts/Presentation/RefereeRig.gd`: Skeleton2D,14 bones incl
  root,3 weighted Polygon2D skins, manually clocked AnimationPlayer watch_idle.
- Source unchanged at `references/referee-approved-separated-master.png`; derived
  fringe-clean RGBA/padding and data in `Assets/Characters/Referee/`.
- Continuous skin avoids idle cutout gaps; deck/boots share exact weights, pelvis
  counterbalances, head/chest/arms/coat move separately, thruster pulse. No new
  generated images needed. Large gestures/mouth animation still need later work.
- Real studio: large and110px synced views, pause/step/speed/scrub/bind/bones/light
  background. Live combat STILL uses the old sheet referee until later integration.
- Referee32PASS; all existing465PASS ->497 total. Five offline guards pass, Main
  startup no ERROR. Restart clock bug fixed; border/wrist mesh foldovers exposed
  by stronger idle fixed via nearest-anatomy border weights and smooth influences.
- No graphics backend in available Godot: NO rendered visual signoff. CPU skin
  samples check geometry, not GPU filtering or looks. Review F6 in graphical Godot
  before implementing battle cues, hall/larger-team/HUD composition or new idles.
- Details/rebuild/evidence: `docs/REFEREE_RIG.md`. Broader intended stages and user
  standing rules: `docs/ARENA_REFEREE_DESIGN_PLAN.md`, `docs/MUTANT_PRESENTATIONS.md`.

---

## Prior planning request: arena + skeletal referee (superseded by start approval)

Latest decision SUPERSEDES prior referee selection: use uploaded refree.png,
archived unchanged at references/referee-approved-separated-master.png.1024x1024
RGBA,71.1% transparent; visible magenta outline requires derived edge cleanup.
This master has approved visible boots, split coat tails and a separate hover deck.
Keep older image-11 source only for history. No code authorized by "tell me the
plan"; source archive and design notes only. Next: derived cleanup/layer prep,
independent Godot skeleton and strong idle; then event cues and arena integration.

User explicitly paused Select Squad and requested planning, reasoning and image
exploration only. Authoritative next-work specification:
`docs/ARENA_REFEREE_DESIGN_PLAN.md`. Read it before implementation.

- Selected hall: `references/arena-continuous-hall-concept.png`, one painting for
  background + fighting floor. No separate stadium/platform in the planned scene.
- Independent Skeleton2D referee, not a mutant: recognizable existing gold/black
  announcer, microphone and hover base; event-driven idle/intro/side cue/contact
  reactions/result. Synchronize with visible attack contacts/defeat settlement,
  not only early simulation signals. No combat-rule changes or new combatant.
- Standing user rules recorded in docs/MUTANT_PRESENTATIONS.md: stronger readable
  base idles (not rigid cutouts/whole-sprite bob) and larger actual on-screen mutant
  silhouettes, with planted feet/attached equipment and approved attacks preserved.
- MGG reference informs character-first staggered teams/open center/compact HUD,
  not copied assets. Proposed sizes/positions remain unverified starting targets.
- PR38 remains draft for later. Prior unpushed code edits below are preserved but
  DO NOT implement the newly requested hall/referee plan. No new code in this step.
- Generated still art, if selected, is art direction/source only, not a rig or
  animation. Graphical Godot validation is still required after future coding.

---

## In progress: second reference-led visual composition pass (PR38 parked)

User: keep PR for later, no conflicts; focus arena + Select Mutant look against
saved references. Re-read combat HUD, roster/codex, latest Nano Banana sheet and
original uploaded squad layout. No new concept generation.

- PR38 conflict came from squash history only: main35fc4f7 tree == pre-refresh66bf336.
  Merge51506ec preserves the tested tree, pushed to current branch. GitHub then
  reported MERGEABLE/CLEAN. PR remains open, not merged.
- New design edits are local/unpushed: ornate blank navy/bronze panels + bronze
  league plaque from the supplied sheet (22 runtime assets total); squad desktop
  fixed formation/filter bands + independent roster scroll + fixed footer paging;
  mobile retains whole-body scrolling. Compact56x64 desktop medallions,208px cards.
- At1280x720 the engine measured a271px roster viewport with the first card fully
  visible. Desktop bounds/visibility also pass1920x1080 and1024x768.
- Arena now150/164px target fighters, feet(500,414)/(430,460)/(360,506) mirrored,
  46px depth staggering; reference panels/banner/buttons; side portraits sized
  relative to card width;72px action buttons, utilities alongside, bronze move picker.
- Seven Godot suites465PASS (55+62+100+88+18+62+80), Main smoke no ERROR, four offline
  guards PASS. Rules/saves/owned routing/approved attacks/VFX remain unchanged.
- Headless engine only: still NO rendered visual signoff. Do not label references,
  baseline screenshots or coordinate tests as new game renders. Further graphical
  review/user feedback required before calling the design perfect or merging.

See `docs/SQUAD_ARENA_VISUAL_REFRESH.md` for current details/review checklist.

---

## Latest: reference-led Godot Select Squad + arena presentation

Implemented the user-supplied Nano Banana direction, not either rejected arena
concept. Details and graphical review checklist: `docs/SQUAD_ARENA_VISUAL_REFRESH.md`.

- New native round gene medallions, extracted text-free gold/blue/bronze/red button
  frames, compact Back/Clear/Reset, larger roster cards and dark filter fields.
- Actual platform retained: feet now423/455/487 on its top plane, referee212 behind
  combat, narrower side HUD, compact world meters, restrained lights/ground rings.
- Approved attacks/VFX, owned squad identity, combat rules/saves/economy unchanged.
- Archived user reference + four unmodified BEFORE screenshots in GitHub paths.
- Godot headless seven suites447PASS; four offline scope/runtime/presentation guards
  pass; Main startup smoke has no ERROR. Added bundled font's missing importer
  sidecar. Importer UID churn on unrelated textures restored.
- No graphical renderer in this engine: no new rendered screenshot or fidelity
  signoff claimed. Review the real screen/arena in graphical Godot before merging.

---

## Current: player-ready skeletons + pre-battle Select Squad

User approved PR36 VFX (now merged), asked for random dragon personality and both
mutants ready for normal player selection. Corrected scope: NOT a fixed matchup.
Brief exhibition/menu-choice prototype was removed completely. User then explicitly
requested a reference-inspired pre-battle squad screen and generated UI assets.

- Dragon: 3 random 3-second regal clips (weapon challenge, crown taunt, appraisal /
  tail lash), no consecutive repeats. Public flex state/duration retained, random
  idle 4–9s, immediate interruption, feet anchored/sword attached. Cheester muscle
  flex remains unchanged. Builder: build_sovereign_personality.py.
- Main.go_to_combat opens native SquadSelectUI only for NEW encounters; staged draft,
  exactly3 owned UIDs, seven-gene/rarity/attack-type/search filters, stat sorts,
  12-card pagination, Auto-fill, 3 formation slots, sticky native footer. Back cancels;
  Start revalidates/commits owned copies, then original save/loading/normal 3v3 flow.
  Replays bypass selector/snapshot unchanged. Session choices only, no save schema.
- Generated original art: Squad backdrop, gold/cyan panel and gold button; derived blue
  button. Native labels/portraits/controls, nine-slice plates; no flattened UI, fake
  reference mutants, stamina or DNA currency. Source/.gdignore + deterministic
  prepare_squad_assets.py. Other not-yet-rigged owned mutants use ART PENDING marker.
- New tests: playable_mutants (actual six manual Strikes via normal TurnManager),
  squad_select (filters/model/UI7viewport sizes/Main route/Cancel/Start/ownership).
  Final Godot results:428 PASS, zero assertion failures (old323 + playable56 +
  squad49). No SCRIPT ERROR or runtime geometry ERROR. Gene-picker shutdown
  "3 resources still in use" matches unmodifiedc3832e6 under this same4.5.1 build.
- check_playable_scope pins23 files,132 functions; original attacks/poses/delivery/
  VFX composition, economics/ownership/rules/save/menu remain preserved. Renderer
  only adds degenerate-facet culling, because variable arena frames exposed a fading
  Aether polygon triangulation error. Prior VFX-only patch-wide guard is historical.
- Current sandbox lost the previous /tmp toolchain. Rebuilt official-source4.5.1
  headless editor + MSDF support at /tmp/nemsis-godot-source/bin/godot.linuxbsd.editor.x86_64.
  No graphical backend. Headless metrics/import/runtime tests do not prove appearance;
  do not claim screenshots/signoff. Project feature4.7/UIDs preserved. Import UID churn
  restored selectively, new intended assets retained. User's normal Godot needs review.

See docs/PLAYABLE_MUTANTS.md for full usage, scope and evidence limits.

---

## Current all-six VFX polish phase

User said the heavier attacks are very good and approved the motion, then asked
for **all** VFX to be enhanced (not only the initially selected sword effect).
Preserve the approved body/delivery/contact timing. See `docs/VFX_POLISH.md`.
- Effect-only rewrite: `AttackVFX` + pure `AttackVFXComposer` render packets and two
  pooled `AttackVFXLayer` batches (normal smoke/materials + additive light).
- Four original 256px RGBA textures (glow/smoke/flare/spark), under40KiB total PNG.
  Reproducible with `build_attack_vfx_textures.py`, not GIFs/sheets/external packs.
- Prism spectral blade ribbons/facets; Umbra turbulent flame/vapor/embers; Aether
  curved slipstreams/landing fronts/dust; Terra branched fissures/ballistic rocks,
  distinct dragon mineral vs Cheester rind colors; Mecha electricity/pressure/sparks.
- New VFX suite88 assertions, all timelines48Hz, exact scrub/off-on/cleanup, real
  imported textures/studio attachment, finite nondegenerate geometry/no early impact.
  Peak289 commands/648 vector vertices in test, not an FPS guarantee.
- `check_vfx_scope.py` preserves19 rig/motion/contact/delivery/gameplay/save/UI/
  catalog files byte-identical to122ae24. Final Godot run:323 PASS, zero failures
  (old235 unchanged + new88). All prior scope/import/silhouette guards also pass.
- No graphical engine signoff. Headless runtime/packet tests and offline diagnostic
  packet composites are NOT rendered VFX approval. Written user feedback enough.

---

## Current heavy-attack / VFX review phase

Read `docs/ATTACK_CHOREOGRAPHY.md` first; supersedes the initial restrained studies.
- Cheester Rare Mecha+Terra: stronger Reactor Knuckle + new Rindquake ground slam.
- Existing Legendary mutant_063 Crystalline Sovereign: Sovereign's Cleave (Prism),
  Voidflame Breath (Umbra), Aetherfall Execution (Aether leap/dive), Faultbreaker
  (Terra sword/ground rupture). Now 21 parts including hand-parented sword + jaw.
- Shared `AttackDirector`, `MoveChoreography`, `AttackVFX`, stateless actual-track
  socket sampling. Both studios have opponent, VFX toggle, scrub/step/facing/speed.
- Actual battle gene selector chooses explicit named motion/delivery. **Primary
  element damage/status math and existing Strike/Special mana/damage rules remain
  unchanged**; secondary-gene damage math is NOT implemented. No balancing changes.
- New attack tests100 + real battle picker18, existing Cheester55/identity-save62.
  All 235 actual Godot headless assertions pass. Scope guard keeps rules/save/
  progression unchanged and verifies non-attack motion preservation.
- `check_hud_layout.py` has the SAME three stale checks failing before/after this
  pass (60/63), confirmed vs44fdf71; not newly introduced or silently fixed.
- Per-mutant resolver/neutral unconverted marker, narrow save migration, compact
  grouped defeat and Cheester's muscle personality remain. No automatic ownership.
- Base motion rebuilds must be followed by `build_attack_motion.py`.
- Global equipment/anatomy rule: use held item in at least one move; appropriate
  ranged/leap/flying/burrow/crawl delivery and synchronized contact, not universal
  walk/punch. Dragon has no wings; Umbra flame is not a new Pyro gene.
- Only Pyro/Aqua/Terra/Aether/Umbra/Mecha/Prism; Common1/Rare2/Epic3/Legendary4.
- No graphical engine signoff in sandbox. Actual headless engine tests and offline
  composites of sampled poses are not rendered animation/VFX approval. Written
  feedback sufficient; no recording/ZIP required. Draft PR remains for review.

---

# Nemsis — Handoff / Continuation Brief

**Last updated:** 2026-12-07 (current skeleton-integration session)
**Repo:** `aminesalhi77/Nemsis` (Godot 4.7 mobile strategy game)
**Starting base for current work:** `da72a9b` — PR #32 skeleton prototype merged.
**Active branch:** `arena/6b31899f-nemsis` — Cheester defeat-only follow-up.

> This document exists so a fresh agent session on a **different Arena account**
> can pick up where the previous one stopped. Both accounts push to the **same
> GitHub repo**, so the git history is the single source of truth. Read this,
> run the verification commands at the bottom, and you are current.

## Latest: user-approved Cheester; defeat-only follow-up

PR32 is merged (`da72a9b`). The user pulled it on CachyOS/Fish and reviewed Studio:
"its incredible"; they approved the alive skeleton and connected parts. They want
more aggressive attacks eventually, but explicitly asked NOT to include the attack
fix in this part. New mutants are authorized for later separate parts. They cannot
upload a screen recording; accept written feedback instead.

This part changes defeat only: 60 frames / 24 FPS / 2.5s, painful recoil, failed
brace/buckle, eyes closed, fracture at frame 30 into 18 art fragments with cheese
crumbs/armor chips and a single reactor discharge. Presentation-only deterministic
ballistic paths and a short bounce settle fragments above the ground; remains hold
until reset. Normal animations stay connected. Result-card presentation waits for
pending defeat animations (one 6s safety bound), without changing attack choreography,
damage, rewards or rules. Studio scrubbing/reset handles breakup reversibly.

Actual Godot 4.7.2 headless suite: **55 assertions PASS, 0 failures**. New tests cover
release continuity with bone shear, release timing, forward/backward scrub, exact
large-delta/fine-step equivalence, floor bounds, cleanup, normal-state connectivity
and the result barrier. Static guard freezes all approved non-defeat timelines and
art calibration against PR32 and preserves 243 other non-art function bodies.
All existing Cheester PNGs, pivots, texture metadata and other motion data are kept.
No engine graphical render claimed: the same virtual-display limitation remains.
Run `python Scripts/tools/build_cheester_motion.py --defeat-only` to regenerate just
the new defeat spec without touching images or other animations.

Earlier prototype architecture/tooling notes below remain relevant; this section
supersedes the old request to wait for approval before making more mutants.

## Latest: Cheester runtime skeleton prototype (supersedes old sheet guidance)

The user explicitly changed direction: remove mutant sprite sheets, perfect
Cheester as the only rig/art prototype first, get their review, then build more
mutants. This was the original scope; see the newer user approval above. Combat
rules, roster stats, costs, saves and inventory remain unchanged; unconverted
roster entries intentionally use Cheester presentation only.

Implemented runtime `MutantRig` (Skeleton2D + root/18 Bone2Ds + AnimationPlayer),
five JSON timelines, interruptible automatic idle flex every 4–9 animation-clock
seconds, independent blinks, breathing, cape follow-through, reactor pulse and
per-instance idle phase. Smooth overlapping anatomical runtime masks avoid the
original watershed cuts through face/armor. PR31's source PNGs/manifest/master
are unchanged. Fixed the old sidecar writer's full-URI hash and 58 import cache
paths (existing resource UIDs preserved). All 41 mutant sheet PNGs and 41 sidecars are removed, and all runtime
portrait/VS/combat/detail lookups now use the rig/master. Stadium/referee sheets
remain. The two invalid CollectionCollectionArt preloads are corrected.

**Review:** open `Scenes/Dev/CheesterStudio.tscn`, press F6. Full usage, architecture,
prototype limitations and reproduction: `docs/CHEESTER_SKELETON.md`.

**Real engine now available in this sandbox:** Godot 4.7.2 was compiled successfully
from official GitHub source in 22m37s. Executable:
`/tmp/nemsis-godot-source/bin/godot.linuxbsd.editor.x86_64`. Reduced modules,
OpenGL-only, dummy 3D physics; not the official release binary. Python tools:
`/tmp/nemsis-tools/bin/python`. These /tmp tools are not committed/persisted across
sandbox replacement.

**Verification:** actual Godot headless runtime suite PASS (38 assertions, 0 failures), studio/main/
combat scene startup headless smoke tests without script errors, gdparse passes.
Offline original rig IoU 0.9907; new smooth runtime neutral silhouette IoU 0.9998,
no uncovered master pixels. Static guard verifies 244 non-art functions unchanged.

**No graphical engine rendering yet.** Attempted X11/SwiftShader setup failed:
available virtual display reports XRender 0.10; Godot requires 0.11. Offline key-pose
art inspection is NOT engine rendering. Need user recording from Studio or a working
modern display for visual tuning. Rigid cutouts are not mesh skinning or fully
painted hidden surfaces. GPU/mobile performance and complete battle playthrough
are not certified. Existing UID/anchor warnings and two AudioStream exit leaks
remain; do not change unrelated gameplay/audio to hide them.

Commands:
```sh
python Scripts/tools/check_rig.py
python Scripts/tools/check_cheester_runtime.py
godot --headless --editor --path . --import
godot --headless --path . --script res://Scripts/tests/test_cheester_rig.gd
```

Older sections below describe historical UI work. Current skeleton guidance wins.

---


## Shop design brief (DESIGN ONLY — no code yet)

Decided with the user, do not re-litigate:

- **Six categories, in this order:** Buildings · Mutants · Decor · Armory · Boosters · Buildings.
  *(The user listed "Buildings" twice; treat the second slot as unresolved and confirm
  before building — it is almost certainly meant to be a distinct 6th category.)*
- **Mutants == Larvae.** ONE category, not two. The larvae are the purchasable
  item; hatching a larva yields the mutant.
- **Buildings are one-time purchases that then UPGRADE**, Clash-of-Clans style:
  you buy a building once, and tapping it later opens an upgrade path rather than
  a second purchase. So the building card must switch state: LOCKED -> BUY ->
  OWNED/UPGRADE. There is no "buy again".
- **Navigation is a horizontal slider pinned to the BOTTOM** of the screen
  (the category rail moves from the left edge to a bottom bar). Content slides
  horizontally per category.
- **Per-mutant larva identity:** Cheester (cheese wheel), Crystalline Sovereign
  (crystal geode, dragon embryo inside), Wolfskin Warden (wolf pelt + skull clasp).
  Larva medallion sits in the card corner.
- **Mutant cards animate `idle` and `flex` only.**
- Art already on disk: `Assets/UI/Theme/Shop_Backdrop.png`, `Icon_Cat_*.png`
  (6), `Item_Larva.png`, `Larva_{Cheester,Sovereign,WolfskinWarden}.png`.
  Buildings icons come free from the unused `Assets/Buildings/*.png`.
- Mockup generator: `Scripts/tools/preview_shop_layout.py`, output in `Docs/Shop/`.

Design-phase rule: the user is reviewing LAYOUT ART, not implementation. Do not
write Godot scene code until the layout is signed off.

## 1. What the user asked for

A **UI/asset polish phase** for the game's interface, targeting the visual
quality of **Clash of Clans / MGG** mobile strategy games. The user supplied
**5 reference images** (AI-painted mockups) and wants the game's screens rebuilt
to match them.

### Standing instructions — do not violate

These were stated explicitly by the user and still apply:

| Instruction | Notes |
|---|---|
| **UI and assets only** | No gameplay logic changes. No new features beyond listed UI work. |
| **Work "PART BY PART"** | One coherent chunk per turn, each ending in a **Pull Request**. Squash-merge is the established pattern. |
| **Background = painted `BurnedCity_BG.png` only** | No procedural wavy blue canvas, no ocean, no waves/clouds/motes over the map. |
| **HUD laid out with native anchors** | Not custom `scale_factor` scaling. |
| **Style target: Clash of Clans / MGG** | Ornate gold + dark-blue frames, chunky readable buttons, large icons, resource counters top-centre, big bottom nav. |
| **Never regenerate existing ornate/filigree art** | The art already in `Assets/UI/Theme/` that ships and works must not be redone. |
| **Verify user premises against the code** | The user's diagnoses are sometimes wrong. Report the true cause instead of implementing a fiction. Two confirmed cases: they believed `_setup_background()` was commented out (it wasn't, and it was already ocean-free), and that `quest_card` was a duplicate declaration (it was an *undeclared* variable causing a compile error). |

---

## 2. Where things stand — all five screens rebuilt

| Screen | File | Status |
|---|---|---|
| **World Map / base HUD** | `UIManager.gd` | ✅ Done (PR #22) |
| **Combat / arena** | `CombatScene.gd` | ✅ Done (PR #22) |
| **Mutant Details** | `Scenes/UI/MutantDetailUI.gd` | ✅ Done (PR #22) |
| **Main Menu** | `Scenes/UI/MainMenu.gd` + `.tscn` | ✅ Done (PR #23) |
| **Background bug** | `Scenes/UI/RosterUI.gd` | ✅ Fixed (PR #22) |

### Merged PR history

```
#23  32d1c15  Main menu: hero PLAY + destination nav strip
#22  4da842a  UI polish phase: background fix, UI kit, World Map / Combat / Mutant Detail
#21  7b2ca08  Burned-city backdrop, HUD on native anchors, debugger errors
#20  9ebcf8d  Loading-screen hang + remaining warnings
#19  7faf28e  Two-team opener, menu key art, settings screen
#18  dd5dc25  Burned-city sky backdrop
#17  a02f4bb  Cosmic-crystal UI art (ornate panels, card frames, logo, codex)
#16  c767438  Combat timing, Magma flex, screen cleanup
```

### What "done" means per screen

**World Map** — top bar on `UI_TopBar_BG` (commander portrait + name + Town Hall
level left, three currencies centred, utility right). Left-edge vertical stack
(BUILD / SHIELD / QUESTS). Bottom nav on `UI_BottomNav_BG` with 5 tabs:
`SHOP`, `ROSTER`, `ARENA` (⚔ icon), `BAG`, `BASE`.

**Combat** — league banner (`ARENA LEAGUE` + `ROUND n/3`) in a single column above
the turn-order portraits. Fighter cards on `UI_Panel_Side` with portrait in
`UI_Portrait_Frame`, name, level, green HP, blue mana, SPD/ATK. Skinned
STRIKE/SPECIAL, RETREAT bottom-right.

**Mutant Details** — portrait left with rarity caption, `subtitle_label` showing
`Lv.N • Family • Element`, three section cards (CORE ATTRIBUTES / MUTATION TRAIT
/ ARCHIVAL CODEX), LEVEL UP + EVOLVE. EVOLVE is deliberately an **honest inert
goal state**: always `disabled = true` with a tooltip explaining evolution
unlocks at max level. It does not pretend to work.

**Main Menu** (newest) — matches the reference's *structure*:

```
┌──────────────────────────────────────────────────────┐
│ [portrait COMMANDER]           SETTINGS CREDITS QUIT │
│                                                      │
│                    N E M S I S                       │
│            3V3 ARENA · ISOMETRIC STRATEGY            │
│                                                      │
│                  [ painted key art ]                 │
│                                                      │
│                  ▓▓▓ PLAY ▓▓▓   ← gold plaque        │
│  ┌────────────────────────────────────────────────┐  │
│  │  CAMPAIGN  │   ARENA   │   ROSTER              │  │
│  └────────────────────────────────────────────────┘  │
└──────────────────────────────────────────────────────┘
```

`CAMPAIGN` and `ARENA` both route to the world-map hub (it is the only hub
scene). `ROSTER` routes there *and* raises the roster overlay.

---

## 3. Critical technical constraints

Read these before generating any art or writing any layout code. Every one of
these cost real debugging time.

### Art generation

- **`generate_image` never produces true alpha.** Generate on solid **magenta
  `#FF00FF`**, then chroma-key. Working key:
  ```python
  mask = (r > 110) & (g < 130) & (b > 110) & ((minimum(r,b) - g) > 40)
  mask |= (r > 180) & (b > 180) & (g < 90)
  # despill where (minimum(r,b) - g) > 12, then bbox-trim with 2px pad
  ```
- **`generate_image` ignores requested aspect ratios.** Always measure the real
  output and downscale/normalise afterwards. Never trust the size you asked for.
- **Baked-in icons die under 9-slicing.** Generate plain plates; supply icons via
  Godot `Button.icon` or text.
- **Do not regenerate art that already works.** `NEMSIS_Logo.png`,
  `UI_Panel_Clean.png`, `UI_Card_Clean.png`, `MainMenu_KeyArt.png`,
  `TitleSplash_Teams.png` etc. are all final. The user explicitly said the menu
  background is fine.

### 9-slice insets — the big one

- **Insets are in TEXTURE pixels, not fractions.** Fraction-based insets produce
  negative stretch boxes.
- **Two-sided constraint:** inset must cover the drawn rim, AND `2 * inset` must
  stay under the on-screen size. A corner that looks right on a 256px-tall
  texture (2×36 = 72px) is *larger than a 70px button* and Godot squashes the
  slice into a smear.
- **Practical rule:** for small chrome (< ~60px tall), use a **`StyleBoxFlat`**,
  not a 9-slice texture. That is what `style_small_chrome_button()` does for the
  menu's utility cluster.
- All current inset constants are verified by `measure_ui_rims.py`:

  | Asset | Texture | Insets (x / y) |
  |---|---|---|
  | `UI_TopBar_BG.png` | 1024×235 | 24 / 10 |
  | `UI_BottomNav_BG.png` | 1024×247 | 29 / 14 |
  | `UI_Button_Strike.png` | 512×221 | 21 / 14 |
  | `UI_Button_Special.png` | 512×235 | 21 / 14 |
  | `UI_Panel_Side.png` | 512×183 | 17 / 13 |
  | `UI_Portrait_Frame.png` | 192×192 | 20 / 20 |
  | `UI_Button_Gold_Pill.png` | 576×256 | 24 (capped, see `style_gold_button`) |

### Godot / GDScript gotchas

- **`PanelContainer` lays ALL children in the same rect.** Two widgets added
  directly to it overlap. Wrap them in a `VBoxContainer`.
- **`_make_section()` returns the inner body `VBoxContainer`** — add to that, not
  to `right_vbox`.
- **Don't hand-build `TextureProgressBar`s** — use
  `UIManager.create_texture_progress_bar()`.
- **Fixed-size panels overflow when content grows** — use
  `UIResponsiveScript.fit_panel(panel, desired, 20.0)`.
- **`UI_HP_Bar_Fill.png` is already green.** Never tint it green again; the enemy
  tint is `Color(1.0, 0.36, 0.36, 1.0)`.
- **Anchor-laid-out nodes must not have `position` tweened.** A resize re-runs
  layout mid-tween and the tween lands on a stale `home`, stranding the node
  off-centre. Tween `modulate` / `scale` instead, and set `pivot_offset` as a
  ratio of `size`.
- **`.tscn` node headers** are `[node name="Foo" type="Bar" parent="Path"]` —
  both name and parent are quoted. Values like `layout_mode` are unquoted.
- **Multi-line `text = "..."` is invalid in `.tscn`** — emit embedded `\n`.
- **Don't strip `uid://` or `unique_id=`.**
- **New art files need a `.import` sidecar** — use
  `python Scripts/tools/write_texture_import.py <path>` (new files only; its UIDs
  differ from what Godot would generate, so never rewrite an existing sidecar).

### Fonts / glyphs

- **Unproven Unicode glyphs render as tofu.** Only `⚔`, `⚙`, `⬆` are proven
  present in the shipped font. Pre-existing emoji are whitelisted in
  `Scripts/tools/hud_glyph_baseline.txt` (`≈⚡🏟🏠🏰💎📖📬🔍`). Adding a new one fails
  the checker — that is intentional.

### Environment

- **Sandbox re-provisions between turns.** `/tmp/*` and pip packages vanish.
  Rebuild with:
  ```bash
  pip install --break-system-packages tree_sitter tree_sitter_gdscript pillow numpy
  ```
- **A stale checkout can be restored.** If `git log` shows the base commit or
  `Scripts/tools/` is missing, the sandbox restored an old snapshot — run
  `git fetch origin && git reset --hard origin/main` before doing anything.
- **Godot binary is NOT available and cannot be obtained.** The 4.7.2-stable
  release 302-redirects to `release-assets.githubusercontent.com`, which is
  outside the network allowlist. Both the release URL and the API asset endpoint
  fail. Building from source is impractical (hours). **Do not retry the
  download.** Screens must be verified statically or via raster mocks.

---

## 4. How to verify without Godot

There is still no Godot binary in the environment, so nothing has been played.
As of the Wolfskin Warden work there **is** an offline pose renderer, which is
the closest thing to a real look at the animation:

```bash
# Filmstrip of any authored clip, using the runtime's own bone maths
python Scripts/tools/preview_rig_poses.py WolfskinWarden attack_terra
python Scripts/tools/preview_rig_poses.py WolfskinWarden flex 0,16,24,32,44 --scale 0.5
```

It replays `MutantRig`'s hierarchy (child joints relative to parent, rotation
about the bone origin, non-uniform per-bone scale, `root` move/angle/scale) and
composites the cut parts in manifest z order. **Validated against two rigs:** it
reproduces the Crystalline Sovereign rest pose and the Wolfskin Warden cutout at
IoU 1.0000 against both masters. Use it before trusting any new clip.

Three authoring rules it exists to enforce, learned the hard way:

- **Angles are cumulative.** A child inherits its parent's rotation, so a
  forearm keyed at the same magnitude as its upper arm doubles the bend. Keep
  child magnitudes well below the parent's (`CHILD_DAMP` in the motion builder).
- **Positive arm rotation lifts the blade** on a rig whose weapon hangs low.
  Authoring the coil negative sends the sword *up* past the shoulder instead of
  winding down into a strike.
- **A strike window of 2-4 frames** reads heavier than a slow sweep. Long
  anticipation, an almost instant strike, then an eased recovery with overshoot.

The current verification stack is:

```bash
# 52 layout/structure assertions — exit 1 on failure
python Scripts/tools/check_hud_layout.py

# 9-slice insets vs measured rims for all six textured assets
python Scripts/tools/measure_ui_rims.py

# GDScript syntax across the repo
python -c "
import tree_sitter, tree_sitter_gdscript, glob
from tree_sitter import Language, Parser
lang = Language(tree_sitter_gdscript.language()); p = Parser(lang)
bad = []
for f in glob.glob('**/*.gd', recursive=True):
    if '/.godot/' in f: continue
    t = p.parse(open(f,'rb').read()); acc = []
    def w(n):
        if n.type == 'ERROR' or n.is_missing: acc.append(n.type)
        for c in n.children: w(c)
    w(t.root_node)
    if acc: bad.append(f)
print('parse issues:', bad or 'none')
"
```

**Current state: 52/52 checks pass, 0 parse errors, 0 missing `res://` refs.**

### The raster-mock technique (important)

Static checks catch geometry errors but **not** "this looks bad". During PR #23 a
PIL mock was built from the *actual shipped assets* using the *exact constants*
from `_layout_for_viewport()` — same 9-slice maths, same numbers, real fonts.

**That mock found six real bugs the static checks had missed**, including two
that were plainly broken:

1. PLAY's text overflowed its gold plaque.
2. The 9-slice corner would have collapsed (inset > button height).
3. Utility labels ran past their gold rim.
4. Utility buttons were illegible over the arena floodlights.
5. Nav plates overflowed the strip by 5px.
6. The entrance animation tweened `position` on anchored nodes.

**Use this technique for any further visual work.** Approximate 9-slice by
compositing three bands per axis from the real PNG, then paste real text with
real font metrics. It is not Godot, but it is far closer than reading code.

### What still needs human eyes

- Godot's own text layout and font fallback.
- Runtime container solving (`VBoxContainer` sizing after `fit_panel`).
- Anything at aspect ratios far from 1280×720 (the project is
  `stretch/mode="canvas_items"`, `aspect="expand"`, landscape-locked).

**Always tell the user what is unverified.** Do not claim a screen "looks like
the reference" when it has not been rendered.

---

## 5. Parked work — the user will return to it

### Genes / traits + rarity

The user wants a genetics system surfaced in the UI. Current reality:

- **6 traits** exist, one per mutant: `Stoic`, `Frenzied`, `Swift`,
  `Juggernaut`, `Ruthless`, `Vigilant`. Defined as `character_trait` in
  `CharacterStats.gd` (~line 39), applied in `TurnManager._apply_trait_modifier()`.
  Each mutant in `Data/game_data.json` carries its own `trait`.
- **Rarity is a separate flat multiplier** with a **real mismatch** between code
  and data:
  - Code (`CharacterStats.get_rarity_stat_multiplier`): Legendary `1.30`,
    Epic `1.18`, Rare `1.08`, else `1.00`.
  - JSON implies: `1.00 / 1.15 / 1.32 / 1.55`.
- All 10 mutants are **Legendary (7)** or **Epic (3)** — nothing is Common or
  Rare, so the tiers are currently meaningless as a differentiator.

**Open questions the user has not answered:**

1. Should rarity be *derived* from gene count instead of hand-assigned?
2. Does the user want a **5th "Mythic"** tier above Legendary?
3. The user wants **gene logos/pictures** eventually — art does not exist yet.

### Known loose ends

- **Bottom nav has 5 tabs, the reference has 4.** The user was offered a drop to
  4 tabs (removing `BAG`) and has not answered.
- `CAMPAIGN` and `ARENA` on the main menu both land on the same hub. If
  CAMPAIGN is meant to be a real separate mode, that is a **new feature**, not UI
  work — flag it rather than building it.
- Combat `EVOLVE` is intentionally inert. Do not "fix" it without direction.

---

## 6. Repo map

```
UIManager.gd                    World-map HUD + all stylebox helpers + theme
CombatScene.gd                  ~2500 lines, arena UI + combat presentation
Main.gd                         Scene router: go_to_main_menu / go_to_base / go_to_combat
GameManager.gd                  Save data, town hall level, mutants pool
CharacterStats.gd               Traits, rarity multipliers, stat application
TurnManager.gd                  Turn resolution, _apply_trait_modifier()
Data/game_data.json             10 mutants, traits, rarity

Scenes/UI/MainMenu.gd|.tscn     Main menu (rebuilt in #23)
Scenes/UI/RosterUI.gd           Roster grid + mutant detail modal
Scenes/UI/MutantDetailUI.gd     Mutant details panel
Scenes/UI/SettingsMenu.tscn     Settings overlay
Scenes/worldmap.tscn            Hub scene; owns ShopUI + RosterUI overlays
Scripts/Managers/WorldMap.gd    Map camera, island, _consume_menu_handoff()

Assets/UI/Theme/*.png           All UI art (6 generated in #22, gold plate in #23)
Scripts/tools/check_hud_layout.py   52 layout assertions
Scripts/tools/measure_ui_rims.py    Rim measurement + inset verification
Scripts/tools/write_texture_import.py   .import sidecar generator
Scripts/tools/hud_glyph_baseline.txt    Whitelisted pre-existing glyphs
```

### Key `UIManager` helpers

```
style_themed_button(btn)             9-slice dark pill skin
style_gold_button(btn)               gold plaque skin (primary action)
style_small_chrome_button(btn)       flat opaque small button
style_close_button(btn, size, text)  X close button
create_panel_stylebox(...)           ornate panel, gold filigree
create_nav_stylebox()                bottom nav strip
create_side_panel_stylebox()         combat fighter card
create_action_button_stylebox(path)  STRIKE / SPECIAL
create_texture_progress_bar(bg, fill, min_size, max_val, cur_val)
create_mobile_theme()                whole-game Theme
open_roster_panel() / open_shop_panel()   public entry points for the hub
```

---

## 7. Getting started on the new account

```bash
cd /home/user/Nemsis
git fetch origin
git reset --hard origin/main          # guard against a stale restored checkout
git log --oneline -3                  # expect 32d1c15 at the top
python Scripts/tools/check_hud_layout.py    # expect 52/52, exit 0
```

Then read the user's latest message and work **one part at a time**, ending in a
PR. Squash-merge with:

```bash
gh pr merge <number> --squash
```

### Working agreements to carry forward

- **Report the true cause, not the user's stated cause**, when they conflict —
  they have been wrong twice and appreciated the correction both times.
- **Never claim visual fidelity that has not been rendered.** State plainly what
  is verified (geometry, structure, parse) and what is not (looks).
- **Flag scope creep.** Several "obvious" fixes here are features (rarity tiers,
  Campaign mode, evolution) — surface them as questions, do not build them.
- **Keep the checker honest.** When adding a layout rule, add an assertion to
  `check_hud_layout.py` in the same commit. It is the only regression net there
  is.
