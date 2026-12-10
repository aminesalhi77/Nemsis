# Dragon personality and normal-player readiness

The user approved all six attacks and their VFX, then requested a personality
flex for the dragon and both mutants finished for player selection/normal combat.
**These are reusable playable mutants, not a fixed Dragon-versus-Cheester mode.**
The briefly started exhibition/menu/featured-duel work was removed; none is part
of this change. Main Menu, its Arena routing, the normal 3v3 scene and normal
opponent generation remain unchanged.

## Dragon's random personality

The existing public `flex` action now chooses one of three 3-second clips:

- **The Sovereign’s Challenge:** measured sword raise, inspection of the blade,
  a dismissive lift of the chin toward the opponent and a controlled lowering.
- **Beneath My Crown:** taller chest/crown posture, raised chin, open claw,
  subtle jaw movement and a delayed tail counter-sweep.
- **A Worthy Opponent?:** slow forward appraisal and a visible tail lash, then
  a disdainful return to the guarded stance.

This is not Cheester's muscle pose, another attack or a wing animation. Feet stay
anchored, painted parts stay attached, and the sword stays in its gripping hand.
There is no damage contact or extra VFX. Normal idle automatically requests a
personality action at its existing random 4–9 second interval. Explicit FLEX and
victory flourish use the same random action; consecutive clips do not repeat.
Attack/hurt/defeat can interrupt immediately. No timer can restore a taunt after
an interruption, and a defeated mutant cannot taunt.

All clips keep the public `flex` state, identical duration/FPS and completion
signal. The existing adapter, battle FLEX button and studio scrubber therefore
need no variant-specific gameplay state. Cheester has no variants configured and
keeps his exact approved muscle flex. Studio readout shows the actual chosen clip.

Rebuild only these clips with `python Scripts/tools/build_sovereign_personality.py`.
If rebuilding the older full Sovereign rig, run that first, then the approved
`build_attack_motion.py`, then this personality-only builder. Do not regenerate
approved body art or attack motion merely to edit a personality clip.

## Pre-battle Select Squad menu

The user then explicitly requested a reference-inspired menu **before every new
normal fight**, with owned mutant selection, filters and sorting. The earlier
small roster-button experiment was removed in favor of this dedicated screen.
The existing Roster/Detail screens and Main Menu were not redesigned.

1. Use the existing Fight/arena entry from the sanctuary. `Main.go_to_combat()`
   now raises **Select Squad** before saving/loading a new fight.
2. Add any three **owned instances** to the Vanguard / Center / Flank slots.
   Click a selected card or its REMOVE button to remove it; add order determines
   formation order. Two copies of one template remain separate owned instances.
3. Filter by any of Nemsis's seven genes (including secondary genes), attack type
   or rarity, and/or search by name. Sort descending by Level, HP, Attack, Defense,
   Speed or Rarity; Name sorts A–Z. Stats are the actual owned base/trained values,
   not made-up combat power. Missing legacy gene metadata falls back only to that
   mutant's primary element, not invented secondary genes.
4. Filters are combined. Changing them never clears selected mutants. Previous /
   Next page through at most 12 cards per page; filter changes reset to page 1.
5. AUTO-FILL keeps existing picks/order and fills remaining slots from **all owned**
   mutants, highest level first, not only the filtered page. Start requires exactly
   three valid owned instance UIDs. No catalog fighter is auto-granted.
6. START BATTLE confirms copied dictionaries and enters the **existing normal 3v3
   arena** with ordinary generated opponents. Both approved mutants resolve their
   own skeletons, portraits and attacks if selected. Back/Escape cancels without
   saving the local draft or launching a fight. A second Fight request cannot open
   duplicate menus. Deterministic replays bypass selection and retain snapshots.

The screen uses native containers, anchored margins, a scrollable content band,
wrap-aware filters, adaptive card columns and a sticky footer. It is tested at
1920×1080, 1280×720, 1024×768, 844×390, 568×320, 390×844 and 320×568, with 44px
Back/Auto-fill/Start targets inside the viewport and no horizontal content overflow.
Short/narrow screens scroll vertically rather than shrinking touch controls away.

Selection is staged locally until Start, then remembered **for the current session**.
There is no new saved progression field. UID validation runs again at confirmation,
so a removed/consumed mutant cannot remain selected. Existing acquisition/ownership
rules still apply. Fewer than three owned instances produces an explicit disabled
Start rather than fabricating members. No stamina, DNA currency, entry charge or
new reward mechanic is copied from the reference.

`ArenaSquad` is a pure owned-UID resolution/query helper plus session preferences.
Normal opponent generation, formation modifiers, HP/damage/mana/status/traits,
rarity scaling, saves and progression are unchanged. New-player defaults/direct F6
combat retain the existing draft fallback. Player and enemy roster initialization
are separated so choosing the player's squad no longer causes it to be overwritten
while drafting ordinary enemies. The original loading/save/transition code is
preserved behind the confirmation step.

### Original generated UI art

`Assets/UI/Squad/` contains a character-free midnight-navy command-chamber backdrop,
a gold/cyan chamfered panel, and a beveled warm-gold Start button. A subdued blue
button plate is derived from that original gold source for filters/secondary
controls. These are real imported assets used by native Godot styles and controls,
not a flattened screenshot. The selected panel/footer use a nine-sliced plate;
labels, rarity accents, slot contents, portraits and interaction stay native.

Two raw keyed source images are retained in `Source/` under `.gdignore`. Reprocess
with `python Scripts/tools/prepare_squad_assets.py` (Pillow/numpy): magenta key,
edge cleanup, tight crop, appropriate runtime size, transparent safety rim, blue
variant and correct import sidecars. Four runtime PNGs total about 2.1 MiB; sources
about 3.4 MiB. No reference character, fake portrait, text baked into buttons or
stamina-cost art is imported. Named finished mutants use their real portraits;
other owned, not-yet-rigged mutants retain the honest neutral silhouette and an
**ART PENDING** label, not invented art.

## Playable presentation inventory

| Capability | Cheester | Crystalline Sovereign |
|---|---|---|
| Named identity/master/portrait | Own | Own |
| Runtime skeletal art | 18 attached parts + root | 21 attached parts + root, held sword and jaw |
| Idle | Approved | Approved |
| Personality/FLEX | Approved muscle flex | 3 random regal personality clips |
| Gene attacks | Reactor Knuckle / Rindquake | Sovereign’s Cleave / Voidflame Breath / Aetherfall Execution / Faultbreaker |
| Delivery + polished VFX | Existing approved | Existing approved |
| Hurt / interruption | Existing | Existing |
| Compact defeat / revive | Existing | Existing |
| Normal player/enemy mirroring | Existing | Existing |
| Normal roster-to-3v3 selection | Pre-battle owned selection | Pre-battle owned selection |

Unknown/unrigged mutants still show the explicit placeholder, never these named
mutants' art. No other mutant is claimed to be finished by this pass.

## Verification

Final headless runtime results: **428 assertions passed, zero assertion failures**:
Cheester55 + mutant presentation62 + authored attacks100 + VFX88 + gene picker18
+ playable-mutant56 + squad-selection49. No script errors or runtime geometry
errors in the final runs. The pre-existing gene-picker test reports three resources
still in use at shutdown under this reduced4.5.1 build; the exact same shutdown
message was reproduced against unmodified `c3832e6` with the same engine. It is not
hidden or counted as a clean shutdown. Other dummy-physics, legacy UID fallback,
old anchored-Control size and ObjectDB shutdown warnings are noted below.


Run all seven Godot test scripts, including the new `test_playable_mutants.gd` and `test_squad_select.gd`, and:

```sh
python Scripts/tools/check_playable_scope.py
python Scripts/tools/check_attack_scope.py
python Scripts/tools/check_cheester_runtime.py
python Scripts/tools/check_mutant_presentations.py
```

The new integration suite checks random clips, no-repeat behavior, attached parts,
anchored feet, return to idle, interruption and defeat lock. It also drives the
actual pre-battle actions with fixture-owned instances, checks capacity/UID pruning,
loads the **normal 3v3 arena**, verifies selected instance formation order and
named skeletons, then executes all six attacks through the **actual manual Strike
control, TurnManager and battle director**, checking real damage and unchanged
25-mana basic rules. Fixture ownership is restored. The squad-menu suite additionally verifies all
filters/sorts, pagination, Cancel/Start, UID invalidation, native size bounds and
the real Main route contract (recording only the final launch to avoid saving).
The test fixtures are not ownership grants in the game.

The scope guard pins 23 rules/save/ownership/catalog/menu/rig/attack/VFX files to
approved `c3832e6`, and checks other functions plus all non-personality dragon
motion. The earlier VFX-only patch-wide `check_vfx_scope.py` describes the previous
PR's narrower scope, not this authorized personality/roster follow-up; the new
scope guard verifies the VFX composition is unchanged here. A minimal render-layer guard culls
non-triangulable subpixel fading facets exposed by variable-frame-time arena
execution; it changes no authored effect, attack timing or gameplay.

Headless engine tests do **not** certify visual quality. Attacks/VFX already have
user approval; new taunts should still be watched in `SovereignStudio.tscn` (F6,
PERSONALITY button or automatic PERSONALITY toggle), then in a normal battle.
No engine-rendered footage or graphical signoff from this sandbox is claimed.


### Engine evidence / limitations

Validation in this workspace uses an official-source Godot **4.5.1** headless editor
with GDScript, SVG/image imports, FreeType, fallback text server and MSDF glyph
support. The project’s existing 4.7 feature setting and script/resource UIDs are
not changed. This reduced build has dummy physics servers and no graphical
backend; legacy UID path-fallback and existing shutdown ObjectDB warnings can
appear. Those same old warnings also appear on the approved baseline in this engine.
There are no claims of engine-rendered screenshots or graphical fidelity.
Review the actual new screen and taunts in your usual Godot build before merging.


### Reference-led presentation follow-up

See [Select Squad + arena refresh](SQUAD_ARENA_VISUAL_REFRESH.md) for the native
reference-derived controls, platform/feet/referee/HUD composition, baseline
screenshots, 447-assertion runtime results and graphical-review boundary. Combat
rules, approved six attacks/VFX and normal owned-squad routing remain unchanged.
