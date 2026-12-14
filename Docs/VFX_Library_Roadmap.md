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

- 21–30: gene/explicit-style impact accents at authored combat contact; ice,
  lightning and Gravebound variants require their specific mappings.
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

All other slots retain the prior status. In particular, XP, boss victory and
other reward previews are not inferred from a generic victory or reward preview.

### Selected projectile integration candidates

- 11, 12, 16, 19, 20: Pyro, Aqua, Aether, Prism and Gravebound explicitly
  authored ranged moves use their corresponding lab projectile as an additional
  release-to-contact layer. All need real in-game visual/performance testing.
- Other projectile and area concepts are still not integrated. A gene alone is
  not sufficient evidence that an authored beam, dragon, howl or summon should
  be replaced or overlaid with a generic bolt.

### Status integration candidates

- 41, 44, 46, 47, 48: boss healing and attack-up passive, plus poison, burn and
  freeze on their existing turn-trigger signals. These are one-shot accents,
  not ongoing state indicators, and require in-context PC testing.
- 42, 43, 45 and 49 have no identified matching live event and stay lab-only;
  50 continues to use the existing shared grey-ash defeat.
