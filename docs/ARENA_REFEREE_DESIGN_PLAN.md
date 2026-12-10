# Arena + skeletal referee — planning specification

**Status: first referee rig/idle milestone implemented; graphical review pending.**
The user subsequently authorized starting development. See
[REFEREE_RIG.md](REFEREE_RIG.md) for the actual reusable Godot actor, F6 review scene,
32 new runtime assertions and evidence limits. This document remains the design
for later battle-aware clips/arena integration, not a claim those stages exist.
Latest user direction: arena only; replace separate stadium/platform with one
continuous environment; make the referee skeletal and react to the battle; use
MGG's readable, character-first composition as inspiration, not copied artwork or
interface. Make mutant idles visibly stronger and mutants larger on screen.
Select Squad is parked. PR38 remains draft; do not merge it as part of this plan.
Existing unpushed presentation edits predate this specification and do NOT
implement the new continuous environment or skeletal referee described here.

## Latest asset decision / readiness

The latest user-approved master is uploaded `refree.png`, archived unchanged as
`references/referee-approved-separated-master.png` (1024x1024 RGBA). It supersedes
`references/referee-approved-master.png` / image-11.png for future rigging. This new
art explicitly shows boots, split coat tails and a distinct hovercraft deck; retain
those features. The older source is retained only for history, not the active rig.
Pixel inspection confirms real transparency (approximately71.1% fully transparent)
and a visible magenta edge fringe. Remove/despill that fringe non-destructively
in derived runtime art; do not black-key the coat or overwrite the approved source.
No further image generation is necessary to start preparing the referee rig.

Ready: selected continuous hall concept, approved referee master, existing two
mutant rigs/attacks/VFX, normal battle flow and presentation events, layout direction.
Implemented first: derived fringe cleanup, separate rider/deck/thruster layers,
independent native weighted skeleton and watch_idle, with a real F6 review scene.
Continuous weighted skin avoids opening cutout seams within this idle envelope;
large future gestures may still require new hidden-area support.
Still to AUTHOR: contextual referee clips, event/proximity timing adapter,
continuous-hall scene/HUD composition and stronger mutant base-idle motion.
These are production tasks, not assets the user must supply. The rest of the owned
mutant catalog still lacks individual rigs and must retain honest placeholders.
Graphical Godot review remains required; no new animation/arena implementation or
rendered review is implied by this asset selection.

## Authoritative visual references

- User's current arena capture: `Screenshot_20261210_173044.png` in the upload
  directory. It shows the old separate stadium/platform, small low-standing
  fighters, oversized side HUD/rings, and referee lost beneath the turn queue.
- User's MGG battle reference: uploaded `image-10.png`. Borrow silhouette scale,
  left/right staggered formations, open attack corridor and compact combat UI.
  Do not copy its characters, genes, typography, buttons or industrial garage.
- Selected original environment: `references/arena-continuous-hall-concept.png`.
  It is a background-only concept, NOT an implemented Godot scene or screenshot.
  Its rear wall meets the broad floor around the middle of the image; calibrate
  feet to the actual painting, not to an earlier image-generation prompt.
- Older referee identity reference: `Assets/Environment/RefereeSheet.png`, a gold/black
  announcer with pale hair, microphone, cyan details and a small hover platform.
  The current eight-by-four sheet is a likeness reference, not a skeletal rig.
- Mutant art direction: actual Cheester and sword-bearing Crystalline Sovereign
  masters/rigs. Preserve identities, held sword, silhouettes and approved attacks.

## Standing presentation rules — required for future development

1. **Visible idle motion, not an almost frozen cutout.** A normal idle must read
   as alive at the final arena camera scale without waiting for a flex/taunt.
   Coordinate breathing, shoulder/head movement, weight transfer and secondary
   weapon/tail/coat motion. Do not substitute a whole-sprite bob or repeated flex.
2. **Mutants must be large and readable in the arena.** Measure the actual visible
   silhouette, excluding transparent padding. A larger canvas or nominal node
   scale alone does not satisfy this. Preserve anatomy/aspect ratio and distinct
   body types; do not stretch every mutant to identical proportions.
3. Keep feet grounded, hands/items attached and main defeat pieces compact.
   Stronger idle does not authorize sliding feet, detached armor, rubbery joints,
   permanent bouncing or changing approved attack contacts/VFX timings.
4. Review actual Godot motion at arena scale, at 1x and accelerated battle speeds.
   Headless assertions, an AI concept, a PNG cutout or a pose montage do not prove
   that a rig is animated or that the final game looks correct.

These rules also apply when authoring future mutants, not just these two actors.

## 1. Environment and camera composition

Use one coherent painting containing BOTH the rear room and walkable floor.
Remove the old stadium flipbook, raised stone-disc sprite and conflicting
foreground stadium pillars from this battle composition; do not stack them behind
or over the new hall. Remove/retune the old floodlights so the new painted lighting
is not bleached. Preserve unrelated environments and map scenes.

- Original arcane-industrial training hall, grey/bronze floor, restrained cyan.
- No audience stands, floating arena, foreground pit or giant glowing floor rings.
- Fixed side-facing camera; clear central attack corridor.
- Broad low-contrast floor supports readable silhouettes, subtle contact shadows.
- Environment and fighters share one design-space transform so resizing cannot
  move the painted floor independently from fighter feet. Letterbox/extend safely
  where needed; avoid independent aspect-cover cropping that breaks alignment.

### Proposed 1280x720 layout — starting values, not verified coordinates

| Element | Intended placement / size |
| --- | --- |
| Back fighter feet | Left (30%,62%); right (70%,62%) |
| Middle fighter feet | Left (24%,72%); right (76%,72%) |
| Foreground fighter feet | Left (18%,82%); right (82%,82%) |
| Visible mutant heights | Roughly 180–200px rear, 200–220px middle, 210–230px foreground; tune per body type |
| Referee | Rear center near doorway, around x50%, y44–49%; separated from top HUD |
| Referee visible height | Initially 95–115px, subordinate to fighters but recognizable |
| Turn queue | Compact strip centered in upper ~4–13% |
| League / round | Modest caption/plaque, not a large second focal point |
| Action band | Bottom ~12–15%, clear of resting feet and shadows |

The percentages above describe feet except for the referee's approximate visual
region. They must be refined against the selected hall and actual rig bounds.
Small depth-based scale differences are presentation only, never formation buffs.
Keep attack travel/recovery and native facing coherent with the new home points.
Recheck wide tails/swords, bosses and projectile paths before locking spacing.
No fixed Cheester-versus-Sovereign exhibition is introduced: normal owned 3v3
selection and normal generated opponents continue to populate these slots.

### HUD direction, coordinated with larger fighters

The old six large side cards would cover the new outer silhouettes. Do not keep
them unchanged while moving actors into those regions.

- Compact local HP/mana/status displays per mutant; visually connect them to that
  actor without obscuring heads, weapons or adjacent meters.
- Show readable exact HP on focus/selection or a compact label where space allows.
  Do not invent values or remove access to status/HP information.
- Smaller neutral turn portraits at top, clear current-turn indicator.
- Group actions along bottom; maintain existing Strike/Special/gene-choice rules,
  auto/speed/retreat affordances and at least 44px native interaction targets.
- Preserve mouse/touch enemy selection and readable selection/active-turn states.
- Idle rarity/mana cues become subtle; do not compete with authored attack VFX.
- Use Nemsis's navy/bronze/cyan visual language and seven own genes, not MGG assets.

## 2. Referee: independent Godot skeleton, not a mutant

Use the approved `references/referee-approved-separated-master.png`, preserving its likeness
and assembled silhouette. Its resolution is suitable for layered preparation; the
tiny old sheet frames are not the rig source. Do not regenerate the master merely
to begin rigging. The approved still image is NOT a skeleton or an animation.

Proposed native structure: Node2D placement root, Skeleton2D/Bone2D hierarchy,
painted Sprite2D parts and AnimationPlayer clips (or equivalent existing native
rig-authoring helpers). Separate torso/head, upper/lower arms, hands, microphone, split coat panels,
trouser/boot regions and hover-platform pieces. Articulate the jaw only after
proper mouth/underpaint support exists; do not rotate a sliced painted mouth. Add hidden seam/underpaint
support before rotating limbs. Keep microphone attached and hovering base intact.
Retain the visible human boots from the latest master; do not invent mutant
anatomy or combat moves. Boots rest on the independently animated deck; counter
transform or constrain the rider as needed so platform sway does not cause sliding.

- No CharacterStats, gene attacks, HP, mana, targeting, damage, death or ownership.
- Never occupies a fighter slot or blocks target input.
- Read-only presentation adapter observes battle/presentation events.
- Reuse generic rig/transform tooling if helpful, not mutant combat states.
- Skeletal body animation is primary; small visor/platform lights may supplement it.

### Proposed animation vocabulary

| Clip | Intent and trigger |
| --- | --- |
| watch_idle | Continuous breathing, scan left/right, microphone adjustment, coat settling, restrained platform sway |
| match_intro | Confident welcome, open-arm presentation, then return to watch |
| round_call | Brief microphone lift and measured arm sweep at a round boundary |
| indicate_left / indicate_right | Gaze/head/hand gesture toward the actual acting side; not a full shout every turn |
| follow_attack | Eyes/head/upper torso track the source-to-target direction |
| react_heavy | Brief brace/recoil on a visually heavy contact, then settle |
| shield_flash | Turn visor/raise free forearm against a bright close effect |
| duck_sweep | Small duck/lean for a large projectile or sweeping effect crossing his region |
| knockout_call | Restrained acknowledgment after the defeated actor's collapse reads |
| match_result | Announce the actual winning side after defeat settlement; then calm hold/idle |

Start with watch_idle, match_intro, indicate_left/right, react_heavy and match_result.
Add the other contextual clips only after the basic event timing and readability
work. He must not steal attention, randomly celebrate during a defeat, dodge every
basic hit or perform a long gesture for every turn.

### Timing, priority and battle awareness

Current RefereeAnimator chooses a random sheet row every 2.4–4.6 seconds. Replace
that behavior for the new rig; switching a random clip is not battle awareness.

Use existing TurnManager events for match/round/actor/result metadata, but use the
**visual choreography clock** for attack tracking, impact and post-defeat beats.
Simulation damage/defeat signals can arrive before their visible animation.
Existing AttackDirector has contact_reached/completed signals; presentation hooks
may need a narrow adapter later, without changing authored attack data or rules.

- Priority: match result > knockout acknowledgment > important attack reaction >
  round/turn cue > ambient idle variation. Idle breathing/secondary motion may
  continue beneath short upper-body cues if the rig supports safe layering.
- Windup: orient attention; release/travel: follow; actual contact: small reaction;
  recovery: settle. Avoid delayed/stale reactions after the next move starts.
- Pick gene-aware flavor only from actual move metadata and visual intensity:
  Pyro heat lean, Aqua splash recoil, Terra brace, Aether wind/coat response,
  Umbra wary glance, Mecha spark flinch, Prism visor shielding. These are animation
  flavors, NOT new status effects, damage reactions or environmental physics.
- Gate/cool down reactions; do not queue every hit of a multi-hit presentation.
  A harmless distant basic attack may need only a glance, not a full-body dodge.
- Environment proximity matters: react strongly only if the attack/effect passes
  near the referee; use the same stage coordinate space for comparisons.
- Match end cancels stale attack/turn cues. Wait for the existing compact defeat
  settling barrier before a victory announcement; never announce the wrong side.
- Pause and battle speed affect the referee coherently with the combatants.
  Presentation variation must not consume the combat RNG or alter replay results.
  Prefer a presentation-local seeded RNG if non-repeating variants are needed.
- Leaving/restarting combat must clear listeners, tweens and pending cues.

## 3. Stronger mutant idle authoring

Preserve the approved flex personalities: Cheester muscle flex; Sovereign's
non-repeating regal clips. Improve the underlying idle separately.

- Use a readable roughly 2.5–4 second body rhythm; desynchronize actors so all six
  do not breathe in unison. Vary phase without changing combat RNG or rules.
- Cheester: piston/chest compression, shoulder/gauntlet weight, restrained upper
  body counter-rotation; mechanical mass, not a floating balloon.
- Sovereign: deliberate chest/head motion, articulated tail sweep, slight jaw and
  held-sword settling; regal weight, no invented wings or detached sword.
- Tentative arena-scale motion budget: torso/head travel of a few visible pixels,
  secondary weapon/tail tips around 8–16px as anatomy permits. These are starting
  ranges, not a demand for whole-body translation or uniform exaggeration.
- Keep foot contacts planted through the loop and blends. Counter-rotate pelvis,
  chest and head instead of oscillating the entire cutout as one rigid object.
- Attack, hurt and defeat interrupt cleanly. Do not add idle motion on top of an
  approved attack in a way that changes its silhouette/contact/socket alignment.
- Neutral silhouettes remain honest for unrigged mutants; do not silently replace
  them with invented fighters to make an arena preview look more populated.

## 4. Staged implementation / approval gates (future work)

1. Approve referee master concept + overall hall/layout direction. Do not merge PR38 or resume Select Squad work as part of this referee stage.
2. **First milestone implemented:** clean RGBA master, separate rider/deck/thruster
   weighted skins, independent Skeleton2D and watch_idle in RefereeStudio.tscn.
   Graphical review remains pending; a cutout/export is not animation signoff.
3. Integrate continuous hall, new home positions/visible sizes and non-obscuring
   HUD as one coherent presentation pass. Keep normal teams and battle routing.
4. Add minimal referee event-driven clips, then heavier/gene/proximity variants.
5. Improve actual mutant base idles, preserving approved attacks and personalities.
6. Run gameplay/scope/rig/event/timing/layout regression tests, then **graphical**
   Godot review at1x/2x, desktop and short landscape. Review portrait separately;
   do not shrink the battlefield until mutants become tiny again.

Acceptance checks: referee recognizable and not under HUD; six larger readable
silhouettes on the painted floor; open attack corridor; continuous non-frozen
idles; no foot sliding or detached items; correctly timed/sided referee cues;
pause/speed/skip/knockout/result cleanup; no stale gesture queue or normal battle
latency. Damage, elemental math, statuses, turn order, mana, costs, saves, roster
ownership and approved attack/defeat contacts/VFX remain unchanged.

## Evidence boundary

Most of this document describes future stages. Only the independent rig/watch-idle
milestone is implemented and tested; see REFEREE_RIG.md for its exact scope.
The selected hall and any referee master concept are generated still images.
The sandbox's current Godot engine is headless; prior passing suites do not prove
this future design or new motion looks correct. No graphical signoff is claimed.
