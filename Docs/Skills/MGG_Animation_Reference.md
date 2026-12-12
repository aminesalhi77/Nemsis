# MGG-inspired mutant animation: reference and production skill

**Purpose:** A practical, reusable guide for making Nemsis mutants expressive,
coherent and individually recognizable, informed by inspection of the public
MGG Animator viewer and its source structure. This is a guide for original work,
not a specification to reproduce another game's characters, assets or moves.

**Status and evidence:** The viewer's public source and selected animation-data
file listings were inspected, not a frame-by-frame video analysis. Statements
about its architecture below refer to its viewer implementation, not a claim
about the original game's authoring pipeline. We have not independently watched
or measured specific mutant animations in this environment. Timings in this
guide are starting points to adjust, not measurements of MGG. A static code
check cannot establish that animation looks good or joints stay visually joined.

## 1. Standing project rules

- For every mutant animation task, use the MGG Animator as a **reference** for
  comparable creature behavior when accessible. Select and name the reference
  creature and animation; describe what was actually observed. If playback
  cannot be observed, say so and base the design on the available evidence.
- Explain the complete **motion, VFX, reason, rig implications and sequence**
  before writing code. Propose a distinctive expression of this mutant's own
  design, character and genes. Do not present speculation as visual observation.
- Work on **one animation at a time**. After it is finished, stop and wait until
  the user types **c** before beginning the next animation.
- Make movement noticeably expressive and character-specific. Flex means a
  random personality action, not necessarily muscle flexing. Massive, distinct
  VFX must support, not obscure, the acting, contacts and gameplay information.
- A body must remain visually connected through its motion. Start by identifying
  and repairing problematic joints and artwork when necessary; a generic tween
  cannot fix a bad pivot, missing overlap or incorrect attachment.
- Check MyCreativeFX as a possible VFX source, but use third-party assets only
  with confirmed terms permitting the intended game use and redistribution.
- Do not launch Godot, run a headless engine, or take screenshots. The user
  visually tests on PC. Static checks are valuable but do not replace that test.
- Before implementation, fetch and compare `origin/main`; work only on the
  session branch. Finish implementation tasks with a non-draft, conflict-free PR
  and automatically merge it when safe, per the project's standing workflow.

## 2. Research reference and limits

Primary reference: [MGG Animator](https://mgg-animator.github.io/), an unofficial
fan viewer by Cofye and Manuellewe. The site's notice identifies MGG content as
belonging to its owner. Public source is at
[github.com/mgg-animator/mgg-animator.github.io](https://github.com/mgg-animator/mgg-animator.github.io).
No explicit repository license was shown by GitHub when inspected. Publicly
viewable **does not mean licensed for copying**. Do not copy MGG character art,
rigs, animation data, effects, audio, names, exact moves or source code without
appropriate rights. Study general techniques and independently implement original
Nemsis content. When in doubt, request permission or use a clearly licensed asset;
this is practical guidance, not a legal opinion.

### Verified from the viewer's source

- `data/mutants/` contains per-specimen folders. One inspected example lists
  `stand.xml`, `hit.xml`, `attack1.xml`, `attack2.xml`, alternate attack files
  and `fx.xml`. That demonstrates separate data files for that example, **not**
  that every mutant has identical files or that each action is artistically unique.
- `js/xmlParser.js` parses frame data, images, tags and nested sprite/composite
  structures. A key can include frame, x/y, angle, scale, alpha, visibility and
  color changes. Image records include source and destination rectangles and a
  transform matrix. This is broader than merely rocking a single static picture.
- `js/animationEngine.js` advances animation state on a simulation clock and
  interpolates composite position, rotation, scale, alpha and color between keys.
  Nested elements can run or synchronize their own sprite frames. The inspected
  interpolation is linear in the relevant code; do not infer a particular
  easing curve or internal MGG production tool from the viewer.
- `js/animationRenderer.js` applies transforms and recursively draws nested
  visual elements, with visibility and color handling. Parent-child transform
  composition gives useful ideas for maintaining attachments; it does **not**
  guarantee that any given piece of art stays connected.
- `js/transport.js` derives an attack movement schedule from animation labels
  such as start, arrived, return and back, along with scene/target positioning.
  This illustrates coordinating body performance with arena movement.
- `js/fxManager.js` manages time-based effects including sprite/particle-style
  elements, spawn delays, lifetimes and placement relative to self, target or
  background. Effects and body animation are coordinated, not the same thing.

Source links for future inspection: [parser](https://github.com/mgg-animator/mgg-animator.github.io/blob/main/js/xmlParser.js),
[engine](https://github.com/mgg-animator/mgg-animator.github.io/blob/main/js/animationEngine.js),
[renderer](https://github.com/mgg-animator/mgg-animator.github.io/blob/main/js/animationRenderer.js),
[transport](https://github.com/mgg-animator/mgg-animator.github.io/blob/main/js/transport.js),
[effects](https://github.com/mgg-animator/mgg-animator.github.io/blob/main/js/fxManager.js).
These are references, not dependencies to vendor into Nemsis. The upstream project
may change, so re-check claims and licenses before relying on them.

### Repeatable observation worksheet

When interactive viewing is actually possible, record:
1. Viewer URL, mutant name and exact animation; which side it faces and whether
   playback was seen directly or described by the user.
2. Rest silhouette and emotional attitude. What does its center of mass do?
3. Anticipation, primary action, contact, follow-through, recovery and any hold.
   Where possible note approximate time or relative beat, not invented frames.
4. What leads and what follows: torso, head, arms, legs, tail, cloth, weapon.
5. World motion versus body motion: stationary, lunge, leap, recoil or return.
6. Effect origin, path, timing, target reaction, scale and fade-out.
7. How attachment, overlapping shapes and layering preserve the silhouette.
8. Distinguishing idea to **reinterpret**, and elements to avoid copying.
9. Caveats: playback speed, viewport, unusual skins, what couldn't be observed.

Do not treat a marketing screenshot, XML file names, or a single pose as proof
of how a full moving sequence behaves. Ask for a clip or PC observation if that
is necessary to make a specific visual claim.

## 3. Nemsis architecture: inspect before editing

Paths refer to the current mainline and should be rechecked before each task.

- `Scripts/Mutants/MutantVisuals.gd`: identity registry resolves a mutant to its
  own rig, motion and art. Unknown identities normally resolve to `Unrigged`.
- `Scripts/Mutants/MutantRig.gd`: shared data-driven skeleton/animation player;
  reads a mutant's rig and motion JSON, constructs parts and handles playback,
  synchronization, sockets and several identity-specific effects. It has legacy
  Cheester defaults: inspect the actual call path rather than assuming defaults
  are always used. Shared code does not imply shared body layout or motion.
- `Assets/Mutants/<name>/*_Rig.json`: mutant-specific part layout, parentage,
  origins, textures and rest-pose information. Inspect the actual schema.
- `Assets/Mutants/<name>/*_Motion.json`: mutant-specific animation clips and
  timing; inspect available tracks, metadata and impact information rather than
  inventing field names. Check the entire affected clip and any shared data.
- `CombatSpriteAnimator.gd`: combat-facing adapter and animation state interface.
- `Scripts/Mutants/AttackDirector.gd`: coordinates a shared clock for pose,
  movement, effect sampling, contact and completion. Respect existing timing
  and callback contracts; do not apply gameplay damage from visual code twice.
- `Scripts/Mutants/MoveChoreography.gd`, `AttackVFX.gd`,
  `AttackVFXComposer.gd` and the visual controller: delivery, visual effects,
  scene placement and battle presentation. Confirm paths and callers first.
- Studio or test scenes can reveal intended preview workflow, but do not run
  Godot or take screenshots under the standing user instruction.

Do not refactor every mutant's system to implement one move. Changes to shared
code must explain impact on existing mutants and be guarded by identity/data;
test the regression surface statically and specify what needs PC review.

## 4. Design a unique performance first

For every animation produce a short design sheet **before code**:

| Area | Questions to answer |
| --- | --- |
| Identity | What makes this particular creature different in personality and anatomy? |
| Function | Idle, personality/flex, attack, hurt or defeat? What must gameplay communicate? |
| Silhouette | What recognizable, readable pose defines the action at small size? |
| Grounding | Where are feet, claws, wheels or the point of suspension? What anchors weight? |
| Lead and follow | Which part initiates? Which parts lag, overlap or settle? |
| Poses | What are rest, anticipation, strongest action, follow-through and rest? |
| Timing | Relative hold, acceleration, contact and recovery; why does it feel heavy/fast? |
| Rig | Parent chain, pivot positions, art overlap, needed new art and layering. |
| Effects | Emitter/socket, onset, travel, contact, decay, palette and scale. |
| Camera/combat | Target direction, proximity, contact moment, HUD and return behavior. |
| Risk | Clipping, disconnected joints, mirroring, small-size legibility and busy VFX. |
| Verification | Static checks and explicit PC visual checks. |

Use original ideas tied to the mutant's established design. A heavy stone
creature may shift weight before moving, while an aquatic creature may flow and
coil; these are general principles, not claims about specific MGG footage. An
idle should feel alive without disguising a loop. A flex should be a memorable
personality action, not merely a longer idle or automatic muscle pose.

### Timing and spacing

- Favor clear contrasting beats over many equal little oscillations. Hold a pose
  long enough to read; accelerate into the action; allow follow-through to settle.
- Heavy motion often benefits from a longer preparation, grounded weight shift
  and delayed settling; quick motion can have a brief hold then a sharp release.
  Adapt to the character rather than imposing a universal recipe.
- Offset secondary movement from the main action: head/neck, tail, hair, cape,
  cables or accessories may follow at different times and amplitudes.
- Test beginning/end continuity for loops and transitions. Avoid identical keys
  with only scale or global bob changed unless a restrained motion is intended.
- For an attack, author one coherent sequence: anticipation → delivery/contact
  → reaction → follow-through → return. Align gameplay contact with actual hit,
  not merely when the attack button is pressed.

## 5. Prevent disconnected or intersecting anatomy

Connected-looking movement requires correct **art and rig**, not just a shared
skeleton. For each visible joint, record the parent, child, shared pivot, skin
coverage and layer. Check neck, shoulders, elbows, wrists, hips, knees, ankles,
wing roots, tail roots and any equipment mounts relevant to that mutant.

1. Inspect rest pose and source cutouts. Ensure hidden overlap/underpaint exists
   behind each articulation through its planned range; cropping pieces exactly
   at a seam tends to reveal transparent gaps during rotation.
2. Align the child pivot to its anatomical joint in the parent's coordinate
   space, and ensure it is actually parented to the correct control. Parent
   motion should carry the child before local motion is applied.
3. Check how attachment transforms, local offsets, scaling, negative mirroring
   and draw order interact. Avoid applying the same world motion twice.
4. Preserve necessary overlap while avoiding obvious body-part penetration.
   A seam cap/underlay or a continuous-surface deformation may be appropriate,
   but can hide detail or create distortion; choose per anatomy, not globally.
5. Inspect rest, anticipation, extreme rotation, contact, recovery and both
   facings. An analytically coincident pivot is not proof the visible art joins.
6. Avoid aggressive scale stretches at joints, unsupported rotations and hard
   flips. Where a single rigid piece cannot deform naturally, revise the cutout
   layout or use an appropriate original deformation technique.
7. If a known problem persists (e.g. Crow Reactor's historical disconnected
   parts), do not claim it was visually fixed based on parsing or numeric checks.

Static possibilities: parse all referenced paths; check parent keys exist,
cycles are absent, frames and numeric values are valid, and test transformed
joint points at representative samples if the format supports it. These detect
certain structural errors only; transparent gaps and clipping require PC review.

## 6. Animation categories and quality bars

### Idle
- Establish identity, stable balance and a readable silhouette at rest.
- Layer body breathing or energy with deliberately staggered secondary motion;
  vary behavior thoughtfully without random jitter or a synchronized metronome.
- Loops must connect smoothly and never drift the actor or its attachments.

### Personality / flex
- Choose a specific intention: examine equipment, stalk, posture, play or react.
- Build a beginning, deliberate action and readable resolution. Keep the action
  distinct from combat and preserve the transition back to idle.
- Random triggering must not interrupt attacks, hurt, defeat or control flow.

### Attack
- Each move must have its own intention, silhouette and gene-appropriate effect;
  do not give every mutant the same generic lunge with a differently colored orb.
- Melee: coordinate body anticipation, world-space approach, strike reach,
  impact, follow-through and return. Keep footing and target spacing plausible.
- Ranged: show charging/release at the actual source, projectile travel, target
  contact and recovery; the projectile must not appear before the release.
- Synchronize animation, movement, VFX, sound and damage around one contact event.
  Ensure contact is committed at most once and error/cancel paths do not hang.
- Support mirrored teams, target location, speed changes and missing visual
  resources. Maintain battle UI and camera restoration, KO and turn sequencing.

### Hurt and defeat
- Reaction should read as an external force from the impact, with distinct
  anticipation-free recoil and a controlled return unless defeated.
- A defeat must stay locked and not accidentally restore idle/flex; preserve
  gameplay end sequencing. Effects and debris must not imply permanent death.

## 7. VFX direction

The user wants **massive, distinct VFX**. Make them impressive through staged
composition, a powerful focal impact, and layered shape, not just enormous
opaque particles. The mutant's silhouette, target and HP must remain readable.

For each effect document: (1) color palette and gene identity, (2) emitter and
space, (3) wind-up accents, (4) release/trail shape, (5) contact flash and
secondary reaction, (6) follow-through/decay, (7) duration and cleanup.

- Anchor effects to meaningful sockets or target positions; use the same sampled
  animation time as the body where supported. Distinguish local and world space.
- Preserve contrast and outline; reserve the strongest burst for the impact.
  Make distinct shapes and timing for different moves, not color swaps alone.
- Account for zoom, mirroring, target distance and arena edges. Avoid hiding
  other combatants, UI prompts or attack feedback for an extended period.
- Clean up nodes and materials after cancellation, scene exit, interruption or
  defeat; avoid unbounded particles and expensive per-frame resource allocation.
- Use original or properly licensed effects. MyCreativeFX is a candidate source,
  not blanket permission to redistribute anything from it.

## 8. Production and review checklist

1. Fetch and compare main. Inspect mutant identity, art, rig, current clip,
   consumers and related tests; do not modify unrelated assets or work.
2. Research a comparable MGG reference where actually accessible. Record exact
   observations and uncertainty. Plan original behavior, poses, rig and effects.
3. Present the plan to the user **before coding**. Work on the requested single
   animation; do not silently move on to the next one.
4. Repair the relevant rig/cutouts if the action would otherwise tear or overlap.
   Bound all shared-code changes and preserve other mutants' behavior.
5. Author timing, motion, layered effect, contact and cleanup in the existing
   architecture where appropriate. Preserve gameplay separation and save data.
6. Run applicable static parsers and focused validators without running Godot.
   Validate references, frame bounds, hierarchy and any impact/cleanup contracts.
7. Report **what was checked**, what remains uncertain, and precise PC review
   points: both facings, joint extremes, silhouette at battle scale, timing,
   target contact, VFX and transitions. Do not call visual quality verified.
8. Open and automatically merge a non-draft, conflict-free PR when safe.
   Stop; wait for **c** before working on another animation.

## 9. Completion is not visual approval

An animation passes static validation when its files and selected structural
invariants are valid. It is visually approved only after actual playback review
confirms attached anatomy, desired personality, clear timing, effects and
combat behavior. If the user reports a gap or weak motion, investigate and
revise instead of repeating that prior static checks passed.
