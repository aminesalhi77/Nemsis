# Whole-game VFX library: proposed 100-effect roadmap

Follow the permanent quality standard in `Docs/Skills/VFX_Quality_Rules.md`.

**Status: roadmap, not a claim of 100 completed effects.** The existing VFX lab
contains a procedural-fire prototype and an isolated attack-impact timing study.
The impact study's fragment motion has a native C sampler and GDScript fallback.
Ten studies explore fire, water, lightning, frost, earth, Aether, Umbra,
Mecha, Prism and Gravebound projectile motion with a native trail sampler and fallback.
Distinct cast cues and impact endpoint alignment have been added but not visually reviewed. Healing, shield formation and shield
break studies use native status-mote sampling with a fallback, as do damage
buff, defense buff, poison, burning, freeze and stun. These nine status studies
have added native-sampled accents awaiting visual review; shared defeat is
unchanged. Claw rake, blade crescent,
cross-cut and piercing thrust, heavy blow, ground stomp, armor deflection, armored punch, spinning sweep and falling strike have lab-only native-path
studies. Their distinct anticipation and contact accents are experimental, not
verified combat-event synchronization. Gold, DNA and
XP reward studies have native-sampled motion. Construction, upgrade and repair
have lab-only native-sampled building studies, along with town signal, mine
extraction, vault deposit, vault full, habitat activity, resource ready and
builder dispatch. Each has additional activity-specific secondary motion,
which still requires visual review. Parent transfer, mixing, incubation, activation, progress,
cancellation, larva arrival, hatch light, rarity reveal and completion indicator have breeding studies.
All ten include native-sampled secondary accents and fallbacks awaiting visual review. Hover, press, confirmation, tab selection, panel arrival
and dismissal, unavailable action, tooltip, item pickup and placement have UI
interaction studies. All ten include a second native-sampled accent layer,
awaiting visual review; no actual UI actions are performed. Level-up, unlock, common, rare, epic, boss-victory and daily offer reveal
have progression studies; common/rare/epic use existing inventory colors.
All ten reward and progression studies include a new native-sampled accent layer,
still awaiting visual review.
Ten elemental-impact studies cover
fire, water, ice, lightning, earth, Aether, Umbra, Mecha, Prism and Gravebound;
each now has an additional element-specific follow-through layer awaiting review.
Ten corresponding area/ultimate studies explore waves, fields and sweeps, with
element-specific secondary motion; lightning strikes are staggered in the lab.
These additions also await visual review.
Ten ambient/transition concepts are lab-only and have secondary native-sampled
accents awaiting visual review; even ambient loops are currently finite replay
studies. The shared grey-ash defeat and gameplay portal are not
replaced. **Progress: 99 of 100 candidate slots have experimental studies**
(10 melee, 10 projectile, 10 elemental impact, 10 area, 9 status, 10 reward,
10 building, 10 breeding, 10 UI, 10 ambient/transition). The lab
also has a generic impact timing study and a separate fire-plume prototype;
they are not counted as additional completed roadmap slots. The remaining slot is
the existing shared grey-ash defeat; it has not been replaced or counted as a
new lab prototype. All lab studies are early
procedural prototypes, not finished effects, visually approved art or
combat/gameplay integration. Existing effects
elsewhere in the game are separate and have not been re-evaluated here. Names
below are design slots, not promises that recolors count as separate effects.
Each needs its own motion, staging, timing and in-context review.

## Direction and constraints

- Dark fantasy sci-fi, readable silhouettes, bright but brief focal accents;
  retain each mutant's distinctive motion and gene identity. Effects must not
  obscure fighters, HUD, player paths or important information.
- The project currently specifies Godot's **Mobile** renderer. On supported
  Linux devices that is typically Vulkan; Compatibility is OpenGL. Do not change
  the renderer globally without device tests. Canvas shaders, CPU/native motion,
  and particle renderers are distinct pieces; C/C++ does not magically make GPU
  rendering faster. Native binaries remain optional and platform-specific.
- Use the existing `AttackVFXComposer` release/impact frames and rig sockets
  when integration is approved. Never change damage, hit timing, saves, or
  gameplay just to accommodate a visual. Lab-only experiments do not touch them.
- First pass timing targets, not final rules: local attack anticipation ~0.15–0.3s,
  contact peak ~0.04–0.10s, visible release ~0.3–0.6s; sync actual contact to
  its existing animation event. Large/boss moves can take longer when readable.
  Avoid rapid full-screen flashes, excessive shake, and indefinite overlays.
- No static image pretending to be fire: fire should deform over time. Animated
  particles, procedural shaders, animated meshes or genuinely authored animation
  can be combined as appropriate. Avoid unlicensed asset reuse.
- Ship in reviewed batches: prototype, visual test at gameplay size and speed,
  adjust, integrate, profile on target devices. Include renderer fallback tests,
  overlapping effects, reduced-motion/flash consideration, and restart/cleanup.
  Quality and variety take priority over quickly producing 100 names.

## Candidate slots

### Combat movement and contact (01–10)
01. Light claw rake; 02. Heavy crushing blow; 03. Blade crescent; 04. Twin cross-cut;
05. Armored punch; 06. Ground-stomp shockwave; 07. Piercing thrust;
08. Spinning weapon sweep; 09. Falling strike; 10. Block/armor deflection.

### Elemental projectiles (11–20)
11. Fire bolt with breaking tail; 12. Water lance; 13. Frost shard;
14. Lightning arc; 15. Terra boulder; 16. Aether comet; 17. Umbra tendril;
18. Mecha plasma round; 19. Prism splinter; 20. Gravebound spectral skull.

### Elemental impacts (21–30)
21. Fire burst and cinders; 22. Water crown and droplets; 23. Ice fracture;
24. Lightning branching contact; 25. Earth upheaval; 26. Aether starburst;
27. Umbra implosion; 28. Mecha sparks and fragments; 29. Prism refraction break;
30. Gravebound grasp and wisps.

### Area and ultimate attacks (31–40)
31. Rolling flame wave; 32. Tidal sweep; 33. Ice-spike field;
34. Forked lightning storm; 35. Terra fault line; 36. Aether falling stars;
37. Umbra vortex; 38. Mecha orbital salvo; 39. Prism beam sweep;
40. Gravebound spectral eruption.

### Combat states (41–50)
41. Healing; 42. Shield form; 43. Shield break; 44. Damage buff;
45. Defense buff; 46. Poison; 47. Burning status; 48. Freeze;
49. Stun; 50. Shared grey-ash defeat (preserve existing approved direction).

### World buildings (51–60)
51. Town Hall signal; 52. Gold mine extraction; 53. Vault deposit;
54. Vault full indicator; 55. Building construction; 56. Building upgrade;
57. Building repair; 58. Habitat activity; 59. Resource ready;
60. Builder dispatch.

### Breeding and larvae (61–70)
61. Parent energy transfer; 62. Breeder activation; 63. Gene mixing;
64. Incubation pulse; 65. Breeding progress; 66. Successful larva arrival;
67. Larva hatch; 68. Rarity reveal; 69. Cancellation dissipation;
70. Breeding complete indicator.

### UI interactions (71–80)
71. Button hover; 72. Button press; 73. Confirm; 74. Unavailable action;
75. Tab selection; 76. Panel arrival; 77. Panel dismissal; 78. Tooltip reveal;
79. Inventory item pickup; 80. Inventory item placement.

### Rewards and progression (81–90)
81. Gold reward; 82. DNA gain; 83. XP gain; 84. Level-up;
85. Unlock reveal; 86. Common reward; 87. Rare reward; 88. Epic reward;
89. Boss victory; 90. Daily offer reveal.

### Ambient and transitions (91–100)
91. Arena embers; 92. Ambient stardust; 93. Mutant selection highlight;
94. Campaign node activation; 95. Boss node warning; 96. Fight transition;
97. Victory transition; 98. Defeat transition; 99. Scene loading accents;
100. Mutant arrival flourish. Portal visuals remain unchanged; size/alignment
only under the existing requirement.

## Research

- Godot renderer overview: https://docs.godotengine.org/en/4.4/tutorials/rendering/renderers.html
- Godot 2D particles: https://docs.godotengine.org/en/4.4/tutorials/2d/particle_systems_2d.html
- Effect rhythm and anticipation: https://vfxdoc.readthedocs.io/en/latest/vfx/authoringvfx/
- Readability and impact hierarchy: https://www.vfxapprentice.com/blog/10-league-of-legends-vfx-design-tips

These are design references, not permission to copy artwork or assets. No
performance, renderer portability, animation quality or gameplay compatibility
claim is established until tested on the user's devices.

## Integration pass (PC verification pending)

Lab visual approval has been given by the user, but actual game placement,
scale, appearance, cleanup, performance and native/fallback behavior have not
been tested in Godot. The following are wired as additional presentation only:

- 21, 22, 25–30: gene/explicit-style impact accents at authored combat contact.
  Ice and lightning mappings exist but no current authored move uses their
  explicit style, so 23 and 24 do not count as live integrations.
- 52, 55, 56, 59, 60: mine collect, new construction, completed upgrade,
  full production storage and upgrade-start dispatch respectively.
- 62, 63, 66–69: successful breeder start, committed-result mixing and arrival
  reveal, successful larva-machine hatch/collection, neutral rarity reveal,
  and successful cancellation.

These entries are **integration candidates**, not in-context approvals. All
other prototype slots remain unintegrated unless the existing game already had
separate effects for those events (including the preserved grey-ash defeat).
Do not attach absent mechanics or mock artwork to arbitrary actions just to fill
the list. Some studies require adaptation from fixed lab coordinates, reference
art, duration, or finite previews before they can work at the real event.

### Additional UI / result integration candidates

- 71, 72, 75, 76: hover, press, tab selection and arrival on the inventory UI.
- 81, 82: campaign gold only after a successful positive claim; Breed DNA after
  a successful saved item transaction in the targeted DNA menus.
- 94, 95, 97, 98: campaign node/boss selection accents and normal combat result
  victory/defeat accents. These are finite overlays, not new transitions or
  campaign progression rules.

Other reward previews are not inferred from generic victory or reward text.

### Selected projectile integration candidates

- 11, 12, 16, 19, 20: Pyro, Aqua, Aether, Prism and Gravebound explicitly
  authored ranged moves use their corresponding lab projectile as an additional
  release-to-contact layer. All need real in-game visual/performance testing.
- Other projectile and area concepts not listed below remain unintegrated. A gene alone is
  not sufficient evidence that an authored beam, dragon, howl or summon should
  be replaced or overlaid with a generic bolt.

### Status integration candidates

- 41, 44, 46, 47, 48: boss healing and attack-up passive, plus poison, burn and
  freeze on their existing turn-trigger signals. These are one-shot accents,
  not ongoing state indicators, and require in-context PC testing.
- 42, 43, 45 and 49 have no identified matching live event and stay lab-only;
  50 continues to use the existing shared grey-ash defeat.

### More integration candidates (PC verification pending)

- 02, 03, 05, 09: heavy, crescent, armored punch and falling-strike
  contact/follow-through on explicitly named melee/leap clips.
- 35 and 40: local Terra fault-line and Gravebound spectral ground follow-through
  on explicitly named ground-wave clips. These do not add area damage.
- 74, 80, 84, 86–88: larva-placement failure/success, selected-mutant level-up,
  and matching Common/Rare/Epic committed offspring reveals.

An integrated accent is not yet an in-game quality or performance approval.

- 64 and 70: breeder-menu incubation on opening an active job and a completion
  cue on an observed waiting-to-ready transition. Neither cue commits a claim.

- 17, 32, 36, 37, 39: Umbra's authored maw delivery and contact-local
  Aqua tidal, Sovereign aetherfall, Umbra maw and Prism fracture accents.
  These are visual follow-through, not extra damage or new targets.
- 91, 92, 96: looping low-opacity arena embers and island stardust, and a
  fire transition accent synchronized to the existing transition progress.
  Runtime fit, overlap, performance, and seam behavior need PC testing.

All other previously unintegrated styles remain lab-only. No unverified event
is substituted just to count a slot as integrated.

### Audited integration count (PC verification pending)

**99 of 100 slots have at least one live event hook**, with another slot (50)
covered by the existing preserved grey-ash defeat: **100/100 including that
pre-existing effect**, not 100 newly integrated effects. The count covers:

- Melee: 01–10 (10); projectile: 11–20 (10).
- Impact: 21–30 (10); area: 31–40 (10).
- Status: 41–49 (9); building: 51–60 (10).
- Breeding: 61–70 (10); UI: 71–80 (10).
- Reward/progression: 81–90 (10); ambient/transition: 91–100 (10).

New this pass: 93 only on a successfully added squad member, 99 in the
loading status area (not on the portal), and 83/89 only after a saved campaign
claim. XP uses an actual squad roster delta, including level-ups, not nominal
reward text; the boss flag is from the validated level. A hook is not a promise
that every game instance or context of that event is covered. All these counts
are code-level candidates, **not** PC-tested effects or quality approvals.
After the earlier replacements, seven previously used library slots lost their
live hooks. They have since been added back as extra sampled phases alongside
the new effects (see latest note below). This is a code-path audit, not visual
or Godot runtime approval.

### Additional event hooks

- 51 and 54: selecting the real Town Hall or an actually full Gold Vault.
- 58 and 100: after a saved habitat assignment, activity on the habitat and,
  only when its assigned mutant's real rig is available, an arrival flourish.
- 61 and 65: parent-transfer accent after successful breeding start, and a
  progress accent only on observed 25/50/75 percent milestones while the menu
  is open. Neither changes breeding state or grants anything.
- 77: the inventory's explicit close/cancel path plays a bounded dismissal;
  placement handoff remains immediate. 85: a real new achievement unlock
  while the achievements panel is visible, not on reopening old unlocks.

All require in-context and lifecycle testing. Animation and native fallback
checks below do not establish in-game rendering quality or performance.

### Further real-event hooks

- 53: after a positive gold collection, one nearest placed Gold Vault plays a
  deposit accent as a visual representative of the shared gold pool. The game
  does not track separate vault balances; the effect does not add gold.
- 73: successful confirmed breeding cancellation shows a short confirmation
  accent; failed cancellations and dismissing the dialog do not.
- 78: actual inventory tooltips use their existing text and Godot's tooltip
  lifecycle with a mock-free reveal accent. 79: beginning building placement
  from inventory adds a pickup accent to the real ghost; cancellation stays safe.

These four candidates still need Godot/PC checks of tooltip sizing, placement
handoff, muted UI overlap, nearest-vault choice and native/fallback rendering.

### Remaining 22: full integration audit

The generic `ranged_ice`, `ranged_lightning` and `ranged_earth` projectile
styles now have delivery adapters (13–15) alongside the existing ice/lightning
impact mappings (23–24). All five are reachable only when a non-Rift authored
ranged motion explicitly requests the matching style. No current mutant attack
JSON does so; consequently they are **not** counted as live integrations. The
existing ground waves, beams, continuous dragon, summons and unrelated attacks
remain unchanged. Optional smoke tests cover these guards, but were not run in
Godot.

The following was the gap audit before the user-approved replacements:

- 01, 04: no verified matching claw rake or double cut on an existing clip.
  07 and 08 are now opted in as stylistic staff-drive and phantom-blade contact
  accents; the exact movement match needs visual review.
- 13–15, 23–24, 33–34, 38: the intended projectile/contact/area action
  is not present on a current matching authored attack; an elemental gene
  alone does not make it a frost shard, lightning storm, boulder or salvo.
- 10, 42–43, 45, 49: now connected to provisional campaign boss mechanics, described below. Freeze remains separate from stun.
- 57: now hooked to optional Gold Mine maintenance after a successful saved repair.
- 90: now has a daily-deal offer UI and reveal, implemented after the user
  authorized adding the missing systems. PC and disposable-save testing needed.

At the time of that audit, the in-game total was 77 live-hook slots plus the
existing ash defeat. The user has since authorized adding missing mechanics;
the daily offer below is the first such integration.

### Future-ready adapters for all 22 remaining slots

The 22 remaining studies now have explicit presentation entry points for later
content: opt-in motion fields for 01, 04, 06–08, 13–15, 18, 23–24, 31,
33–34 and 38; real-event helpers for 10, 42–43, 45, 49, 57 and 90. See
`Docs/VFX_Future_Integration.md` for exact parameters, guards and ownership.
They do not invent gameplay, alter existing authored moves or render mock cards.
These adapters were initially prepared without new mechanics. The daily-deal
UI has since been implemented; see the current count above. All adapters and
existing live integrations require PC/Godot testing.

### Daily offer implementation (PC verification pending)

The shop now exposes the existing daily deal and plays 90 when that real offer
panel is opened. Purchase is confirmed and rechecks the offer before charging.
Larvae continue through the existing saved-larva transaction. Decoration deals
now stage the advertised level-one building item and gold booster together with
the gem charge and purchased flag, rolling back in-memory changes if saving
fails; placement still uses the existing Town Hall, limit and placement rules.
No Godot or disposable-save tests have run. Short-screen layout, timer rollover,
insufficient funds, blocked saves, backup-only saves, repeated confirmations,
existing deal compatibility and placement must be checked on PC. Other missing
mechanics remain unimplemented, not counted as live integrations.

### Provisional campaign combat mechanics (PC verification pending)

Boss nodes 20, 25 and 30 now use Bastion, Bulwark and Concussion respectively;
the map preview describes these mechanics. Bastion grants a one-time shield at
half HP; shield absorption occurs on the committed contact frame and produces
10, 42 and 43 on actual absorption, formation and break. Bulwark reduces
incoming attack damage by 25% from its half-HP activation (45). Concussion
stuns for one turn on every third boss turn if a surviving target takes HP
damage (49). Damage-over-time bypasses shield and reduction; stun and freeze
consume separate turns. World combat indicators and side-card tooltips expose
the state. Balance is provisional, and timing, HUD layout, boss progression,
stacking, death and auto combat have not been tested in Godot. Building repair has since been added; the remaining authored attack slots are still unimplemented.

### Authored motion opt-ins (PC verification pending)

Cheester's Rindquake now uses the ground-contact study 06 at its own feet;
Crow Reactor's existing Mecha discharge has a plasma packet accent 18 during
release-to-impact; Ember Serpent's Furnace Fault has a local flame-wave
follow-through 31 at contact. The existing authored attacks, damage and
character-specific layers remain in place. These are additive candidates, not
proof of visual fit: the stomp/body-slam reading, Crow's packet against the
continuous green discharge, and the serpent's fire/earth blend require PC
review. Neither Godot nor in-game visual verification has been run.

### Gold Mine maintenance (PC/disposable-save verification pending)

A successfully collected Gold Mine accrues one point of wear (0–100 condition).
This provisional cosmetic maintenance does not reduce income, storage or
other functionality, and existing saves start at 100. The mine action dock
shows a free Repair action when worn. It restores condition only after a save
succeeds and triggers 57 only on that success; total save failure rolls back,
and backup-only success is reported. Repair is unavailable while upgrading or
in placement preview. Stored building records preserve condition and accept
legacy records without it. This is not battle damage and does not apply to
other buildings. Its UI, persistence, failure handling, storage/replacement,
VFX positioning and performance need PC tests on disposable saves.

### Additional melee opt-ins (PC verification pending)

Skeleton King's Sovereign Drive adds thrust contact 07 and Dread Cavalier's
Phantom Gallop adds sweep contact 08. Existing rig motion and staff/phantom
blade trails stay in place; these are single-hit visual accents. Their actual
fit to those animations has not been verified in-game and must be reviewed.

### User-approved attack VFX replacements (PC verification pending)

These seven exact rig/motion pairs replace their old composer and library
layers, rather than overlaying the old effect: Gravebound Grasp → claw 01;
Sovereign’s Cleave → cross-cut 04; Tidal Surge → frost shard 13 / ice impact
23; Reactor Discharge → lightning arc 14 / branching impact 24 plus orbital
salvo 38; Faultline Slam → boulder 15; Abyssal Pressure Jet → ice field 33;
Crownfall Rupture → lightning storm 34. Faultline Slam retains an earth impact
25, which fits the boulder. Ground areas use the actual defender's ground
position. The move's original rig motion, gene, target count, hit frame and
damage remain unchanged. Thus the ice/lightning are visual changes only; no
freeze, stun, extra hits or area damage are introduced. In particular, Aqua's
Tidal Surge remains Aqua and the Mecha discharge remains Mecha. Names are also
unchanged. VFX is clock-sampled and freed with the director; attack effects
can be disabled. Original character-specific layers on those seven attacks
are intentionally suppressed, as requested; weapon trails and afterimages
remain. Crow's original continuous green discharge has been replaced for the
Mecha attack, but its separate Pyro and Umbra attacks are untouched.

All ten requested slots now have live code paths, but replacing seven previous
live effects removes their last known hooks: **03, 12, 18, 20, 22, 30, 32**.
Therefore this is **92 live library slots plus existing ash = 93/100**, not
100/100. The muted visual fit, timings, target ground alignment, both sides,
settings, performance, and hit presentation all require PC Godot testing.
No Godot test has been run.

### Seven additional attack phases (PC verification pending)

At the user's request, the seven previously displaced studies are now additional
clock-sampled phases alongside, not replacements for, the newer effects:

- 03: crescent follow-through after Sovereign’s cross-cut.
- 12: water lance during Aqua's frost-shard delivery; 22: water impact after
  the ice contact; 32: a target-ground tidal follow-through.
- 18: Mecha plasma during Crow Reactor's lightning discharge, whose lightning
  impact and orbital salvo remain in place.
- 20: spectral skull during Gravebound's delivery; 30: spectral impact after
  its claw contact.

Each effect is owned by the attack director, uses the existing C/C++ samplers
when present with GDScript fallback, is sampled from the authored animation
clock and is hidden with its attack effect. The extra phases do not add hits,
damage or statuses. The seven old source backups remain in
`Backups/CombatVFX_PreReplacement/`; the original full old composer remains
suppressed for these replacements.

Current code-level inventory: **99 library styles with live hooks plus the
pre-existing shared ash defeat, 100/100**. This is not proof of runtime or
visual quality: combined water/ice and plasma/lightning layers, flashes,
timing, direction, short animation endings, native/fallback parity and
performance all require Godot PC review. The optional Godot smoke tests were
not run, per user instruction. Earlier counts above describe earlier stages.

### Mandatory native game foundation (PC verification pending)

The normal game now checks the C/C++ extension API before opening its main
menu, blocks saving on failure, and exits with an error. Gameplay and UI remain
GDScript; the native implementation currently provides VFX sampling. The lab
is a separate developer entrypoint, not subject to the main-game startup gate.

The floating sanctuary's plus-shaped stardust now uses a dedicated native C
simulation and C++ Node2D renderer, with drift, twinkles and layered glints.
Its live drawing has no GDScript fallback; the older lab preview is unchanged.
Preflight requires the native renderer before changing or restoring a world.
The main-game startup also checks the native library class; other effects check
their own sampler availability. A direct-load or node-creation failure blocks saving.
The active extension descriptor is included; compiled binaries remain local and
must be supplied for each OS and export target. The two normal blinking-star
layers remain GDScript. See `Native/CampaignFX/README.md`. This new look is a
prototype awaiting user visual review. Godot loading, save safety, appearance
and performance remain unverified in Godot.
