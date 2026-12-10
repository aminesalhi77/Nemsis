# Heavy attack / VFX pass

**Latest:** the user approved the body motion. See [VFX_POLISH.md](VFX_POLISH.md)
for the subsequent all-six-effects polish; approved poses, delivery and timing
are unchanged. That pass adds small original texture assets and separate alpha/
additive render batches, while preserving the contracts below.

## Current implementation

The restrained dragon studies have been replaced with authored windup, strike,
follow-through and recovery timelines. All six attacks use `AttackDirector.gd`
in both the actual combat adapter and the F6 review scenes. This is no longer
four unrelated studio buttons disconnected from battle delivery.

| Mutant / gene | Attack | Body and delivery | Frames @ 24 FPS; contact |
|---|---|---|---|
| Sovereign / Prism | Sovereign’s Cleave | Raised sword windup; torso-driven fast cut; contact-aligned approach and follow-through; sampled crystal blade ribbon/shards | 44; frame 20 |
| Sovereign / Umbra | Voidflame Breath | Inhale/head recoil; newly separated lower jaw opens; growing violet-black flame stream reaches target, then sustains briefly; embers | 64; release 24, target contact 32 |
| Sovereign / Aether | Aetherfall Execution | Compress, launch, fold legs, rise to apex, dive with sword; air streaks, takeoff/landing rings and shards | 62; contact 36 |
| Sovereign / Terra | Faultbreaker | Raise sword, drive it down, hold compressed pose; timed ground fissure and rock eruption reach opponent | 58; ground strike 26, target contact 34 |
| Cheester / Mecha | Reactor Knuckle | Larger torso/fist windup, fast committed punch, contact-aligned charge, recoil/recovery; cyan charge/trail and contact burst | 36; contact 17 |
| Cheester / Terra | Rindquake | Raise both fists, compress into a calibrated ground slam; traveling earth/cheese-colored rupture and debris | 52; ground strike 24, target contact 30 |

The dragon does **not** acquire wings or a Pyro gene: Voidflame is supernatural
Umbra flame, and Aether propels the airborne strike. Sword-bearing attacks use
his actual hand-parented sword. Cheester's muscle-showing personality flex is
unchanged. Idle, hurt, personality, compact defeat and save migration are unchanged
in this attack pass. The dragon now has **21 cutout parts plus root**, including
jaw and sword; small dark under-armor bridges support rotating sockets.

## Battle controls and rules boundary

For the two authored mutants, a **gene move selector above Strike/Special** offers
four or two explicit named choices. Select the move, then use Strike or Special.
The selected animation, physical delivery and gene-colored effects are replayed
against the chosen opponent. Choices are retained per fighter for the current
combat. Enemies/unselected fighters use their first authored move deterministically;
there is no random selection masquerading as a gene system. Other/unrigged mutants
keep the existing fallback combat path and have no fake gene choices.

**This is an animation/delivery choice, not new damage mathematics.** Strike still
uses the existing damage and generates 25 mana; Special keeps its existing mana
predicate, 100-mana consumption and 2.5× damage. Elemental multipliers and status
procs still use the mutant's **primary element**, not the selected secondary gene.
This is stated in the selector tooltip. No new stun, knockback mechanic, mana cost,
balance change, random proc, save schema, currency or progression change is included.
Implementing move-specific gene damage/status behavior remains a deliberate later
rules task, not an implicit consequence of new animation/VFX.

Existing combat impact callbacks still reveal target HP, trigger hurt/defeat,
hit-stop, shake, sparks and floating damage at target contact. The presentation
layer itself never writes HP or mana. A killing blow is revealed at contact, not
during the attacker's windup. Existing result/defeat barriers remain in charge.

## One deterministic clock

- `AttackDirector`: temporarily takes ownership of the source animator clock,
  samples actual AnimationPlayer poses, delivery and effects from one elapsed time,
  emits contact once, and restores the source's process flag and exact slot home.
  Completion/cancellation frees the effect with its director. Hurt/defeat can cancel
  without a delayed impact, return tween or accidental revive.
- `MutantRig.socket_at()`: stateless sampling of the **actual animation tracks**,
  including the same interpolation and hierarchy. It never seeks the live actor
  to calculate trails. A test caught an inherited idle blend; directors now clear
  that blend because their windup already begins at bind pose.
- `MoveChoreography`: melee weapons physically meet the target at authored strike
  height, instead of sinking the feet to hit a fixed y-coordinate. Leap has real
  aerial travel. Breath and ground waves stay at their casting origin.
- `AttackVFX`: procedural vector blade ribbons, charge motes, flame layers/embers,
  fracture/rock wave, air streaks, shock rings and impact shards. No external packs,
  particle timers or per-frame random trajectories. Zero delta freezes body, travel
  and effects together. Live animation-speed changes share that same clock.
- Symmetric ankle compensation preserves planted boots through grounded hip
  compression. Rindquake's slam depth is calibrated from its fist alpha geometry.

VFX is support, not a replacement for body movement. Both studios have a **VFX**
toggle to judge the underlying motion alone. Hidden joint art is still limited by
the reconstructed single-view source; small under-armor support does not magically
create an unlimited multi-angle character.

## Review in Godot

Open `Scenes/Dev/SovereignStudio.tscn` or `Scenes/Dev/CheesterStudio.tscn`, **F6**.
The studio now has a rehearsal opponent that reacts at contact. Buttons use move
names/genes. Try each move at 1× and slow speed, mirrored, with VFX on and off.
Pause/scrub and use **+1/24 SEC**; body, travel, target reaction and effect clock
follow the same sample. Inspect sword grip, mouth emission, shoulder/wrist/hip
seams, floor contact, weight, recovery and whether effects are readable rather
than hiding the fighter. The target is a visual rehearsal, not an extra combat.

In battle, put an owned authored mutant in the team, select each named gene move,
then Strike/Special against an opponent. Acquisition/ownership has not been bypassed.
Check secondary-gene delivery, target reaction timing, mirrored enemy attacks,
2× speed, death, retreat and the final result. Other mutants remain neutral markers
until individually rigged.

Written feedback is sufficient. No ZIP or screen recording is required.

## Rebuild / tests

The last command below is deliberately attack-only and must run **after** base
motion builders, which otherwise recreate the old prototype timelines:

```sh
# Optional source/rig regeneration (Pillow, numpy, scipy):
python Scripts/tools/build_sovereign_rig.py
# Optional Cheester base rebuild, or --defeat-only for just defeat:
# python Scripts/tools/build_cheester_motion.py
python Scripts/tools/build_attack_motion.py

godot --headless --editor --path . --import
godot --headless --path . --script res://Scripts/tests/test_cheester_rig.gd
godot --headless --path . --script res://Scripts/tests/test_mutant_presentations.gd
godot --headless --path . --script res://Scripts/tests/test_authored_attacks.gd
godot --headless --path . --script res://Scripts/tests/test_gene_move_picker.gd
python Scripts/tools/check_cheester_runtime.py
python Scripts/tools/check_mutant_presentations.py
python Scripts/tools/check_attack_scope.py
```

Current Godot 4.7.2 headless results: **235 assertions PASS**:
- Cheester regression: 55 (new heavy-attack frame expectations; old rest motions).
- Identity/rig/save/detail regression: 62 (now 21 dragon parts).
- Authored attacks: 100, covering all six actual skeletons/directors, stateless
  socket-vs-live-bone agreement, physical contact, mirrored/2× timing, zero-delta
  hit-stop, VFX-off and backward scrub determinism, aerial travel, articulated jaw,
  interruption, actual battle callback/HP-mana nonmutation, and both real F6 studios.
- Actual battle move picker: 18, including selection routing, lockout, per-fighter
  choice, two/four moves, original mana contract, and bounds/44px action clearance
  at 1920×1080, 1280×720, 844×390, 568×320 and 390×844.

Scope guards verify primary combat/status/turn/mana rules, CharacterStats,
GameManager, SaveManager and compact defeat code are byte-identical to the start
of this pass. 124 existing scene/controller functions are unchanged outside the
explicit selector/choreography hooks. Both catalogs preserve all stats, rarity,
genes and unrelated entries. Non-attack motions are identical to the previous PR
revision. Neutral silhouette checks still pass (dragon 1.0000, Cheester .9998).

The older `check_hud_layout.py` reports **60/63**, with the exact same three stale
source-pattern failures on pre-attack commit `44fdf71` (top bar, banner column,
detail fit_panel). These are not newly introduced failures and were not hidden or
fixed as unrelated work. The new picker has its own actual-engine layout tests.

### Evidence boundary

**Not a graphical signoff.** The compiled Godot engine runs real skeletons,
AnimationPlayer, battle adapters and UI tests headlessly. This sandbox's available
Xvfb remains incompatible with the graphical engine; no rendered VFX recording or
engine screenshot is claimed. Offline composites of Godot-sampled body transforms
were used as authoring diagnostics only. They are not rendered game animation.
Visual feel, source likeness, moving seam quality, VFX appearance and sustained
on-device play still require graphical review.

Environment warnings remain: reduced build lacks system fontconfig, uses dummy
3D physics, and has two pre-existing ObjectDB leaks on shutdown. No large generated
recordings, scratch pose dumps or rejected artwork are included in Git.
