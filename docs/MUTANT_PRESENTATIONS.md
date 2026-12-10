# Per-mutant presentation — review phase

## Implemented in this part

- Added Cheester (`mutant_011`) to the **authoritative `Data/mutants.json`** catalog.
  The fallback catalog alone was not enough. He is now **Rare, Mecha + Terra**;
  his HP/ATK/DEF/SPD and primary element/attack classification are unchanged.
  Rare is an explicitly requested identity change; existing rarity scaling still
  applies normally. No new damage, mana, status, cost or turn rules are introduced.
- Reused existing Legendary **Crystalline Sovereign (`mutant_063`)**, not a new ID.
  Authored genes: **Prism + Umbra + Aether + Terra**. Preserved original base stats,
  primary Prism element and Melee classification.
- Reconstructed a full-body left-facing purple armored dragon **with his sword**
  from the user's cropped main-menu reference. `Dragon_Base.png` is generated
  reconstruction, **not an exact extraction or an approved likeness**. The first,
  rejected winged/empty-handed image is not included.
- Keyed/despilled master; twenty visible rigid anatomical pieces including sword
  parented to the gripping hand; six-pixel seam support for ordinary parts.
  No claim of newly painted hidden anatomy or deformation-quality joints.
- Own rig, master, portrait crop and review scene for the dragon. Explicit registry
  in `MutantVisuals.gd` resolves catalog IDs before stale prototype prefixes.
  Roster, detail, combat portraits, VS intro and combat use it. Rebinding a reused
  animator actually frees/rebuilds the old rig and resets defeat/motion state.
- Unconverted/unknown/hybrid identities use an **explicit neutral silhouette**,
  not Cheester or another named mutant. This is an intentionally visible missing-art
  marker, not completed art for the rest of the roster.
- Native facing is rig metadata; the left-facing dragon is mirrored on the player
  side, while Cheester's existing facing convention stays unchanged.
- Defeat retains pain/fracture, but major pieces converge into a compact overlapping
  pile near the feet. Centers settle within ±14% of master width; small lift arcs
  are 1.5–3.5% of height and bounce 0.3–0.9%. Tiny crumbs/sparks may scatter farther.
  Those center bounds do not mean the full painted width of a sword/tail is 14%.
- Cheester's muscle-showing flex is unchanged. Dragon `flex` is a separate regal
  head-rise/tail personality gesture. Both use the existing random idle countdown.
- Narrow save migration updates only the two reviewed identities' rarity/genes/
  attack metadata. Keeps UID, template ID, level, XP, trained stats, tier, primary
  element, inventory, currency and placed-building data. Tier-2 generated identities
  are excluded from this metadata sync. Save format and writer are unchanged.

## Authored attacks vs playable combat — important

**The current combat UI still uses its existing basic/special system.** This part
adds attack contracts and dragon **skeletal motion studies**, not four selectable
combat moves or multi-gene damage math. Metadata has explicit `planned` or
`presentation_only` status. `play_attack_presentation(key)` is a presentation API,
not a damage resolver. The default dragon combat attack uses his sword pose.

| Mutant | Gene | Authored attack | Delivery | Current state |
|---|---|---|---|---|
| Cheester | Mecha | Reactor Knuckle | melee | Existing attack presentation |
| Cheester | Terra | Rindquake | ground wave | Planned; no new motion/effect yet |
| Sovereign | Prism | Prismatic Cleave | sword melee | Motion study, contact frame 11/24 |
| Sovereign | Umbra | Umbral Lance | ranged | Motion study, contact frame 15/24; bolt not implemented |
| Sovereign | Aether | Aetherbound Descent | leap + sword | Motion study, contact frame 22/24; travel not implemented |
| Sovereign | Terra | Faultline Strike | sword + ground wave | Motion study, contact frame 17/24; wave not implemented |

Next coherent combat part must implement deliberate gene-linked choices, associated
move delivery/impact effects and aggressive motion, without inventing balancing
changes. These are **not random variants**. Required counts: Common 1, Rare 2,
Epic 3, Legendary 4. Only Nemsis genes: Pyro, Aqua, Terra, Aether, Umbra, Mecha, Prism.
The remaining catalog entries have not had their full gene sets authored here.

**Global authoring rule:** any mutant holding a sword/item must use it in at least
one attack. Choose movement and contact appropriate to anatomy, equipment and gene:
ranged shots, leaps, flight for anatomically suitable creatures, burrow/crawl, or
weapon contact—not universally walking up and punching. Do not invent wings for
this dragon. Synchronize the effect/target reaction with the selected move's contact.

## Review locally in Godot

1. Import the project in Godot 4.7.x.
2. Open `Scenes/Dev/SovereignStudio.tscn`, press **F6**. Try each `ATTACK_<GENE>`
   button as well as idle, hurt, defeat and flex. They are explicitly review studies.
3. Pause/scrub, step, toggle bones, face left, and try 0.25–2× speed. Inspect the
   sword/grip, neck, shoulders, hips and knees for gaps/duplicated edges. The dragon
   needs actual graphical review before likeness or joint quality can be approved.
4. Open `Scenes/Dev/CheesterStudio.tscn` and check the grouped defeat pile. His
   existing idle/attack/hurt/muscle flex timings must still look unchanged.
5. In roster/detail/VS/combat, verify Cheester and Sovereign keep separate portraits
   and bodies, including after switching detail entries. Neutral placeholders for
   other mutants are expected for this phase.

Written visual feedback is sufficient; no ZIP or screen recording is required.

## Reproduction and evidence

```sh
# Rebuild dragon only (Pillow, numpy, scipy):
python Scripts/tools/build_sovereign_rig.py
python Scripts/tools/check_cheester_runtime.py
python Scripts/tools/check_mutant_presentations.py

godot --headless --editor --path . --import
godot --headless --path . --script res://Scripts/tests/test_cheester_rig.gd
godot --headless --path . --script res://Scripts/tests/test_mutant_presentations.gd
godot --path . res://Scenes/Dev/SovereignStudio.tscn
```

Verified with the locally compiled official Godot 4.7.2 source engine:
- Existing Cheester runtime suite: **55 assertions, zero failures**.
- New presentation suite: **62 assertions, zero failures**; identity resolution, real texture loading, sword parenting,
  rig replacement/cleanup, native facing, portraits, all four explicit contact times,
  one-shot impact/completion at 1×/2×, personality metadata, defeat lock, pile bounds,
  actual save-load preservation and idempotent metadata migration.
- Headless Sovereign studio startup and full combat scene startup (not a played battle).
- Offline neutral dragon silhouette IoU **1.0000**, no uncovered master pixels;
  Cheester runtime silhouette **0.9998**. These are image-compositing checks, **not
  engine screenshots or proof of moving joint fidelity**.
- Scope guard verifies the 67 existing GameManager functions are unchanged except
  two exact metadata-hook insertions; TurnManager and SaveManager unchanged.
- Existing engine environment warnings: reduced build lacks system fontconfig,
  dummy 3D physics, and two pre-existing ObjectDB leaks on shutdown.

**No graphical engine signoff in this sandbox.** The available old Xvfb is
incompatible with this Godot build; a modern binary download was blocked. Do not
present headless/Pillow checks as a rendered animation approval. Keep this phase
in review until the reconstructed sword-bearing art and moving joints are accepted.
JSON data must be included in any future export preset (`*.json`); this repository
currently has no export preset.
