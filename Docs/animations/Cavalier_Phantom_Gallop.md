# Dread Cavalier — Phantom Gallop (Aether)

## Intent and reference
The skeletal rider and spectral horse approach the defender and strike with a
scythe, then return home. This is Aether melee, unlike the Terra ground stampede.
The MGG Animator skill was reread: inspected viewer source illustrates nested
poses, transport and separate timed effects; no comparable mounted attack
playback was observed. The performance and procedural effects are original. No
MGG or MyCreativeFX assets were used; MyCreativeFX game redistribution terms
remain unverified.

## Motion and combat integration
The dedicated `Animations/attack_aether.json` runs 60 frames at 24 fps. Frames
0–10 gather; 10–30 approach using existing melee movement; frame 30 is the
single director contact; 30–42 follow through; 42–60 return home. Release 18,
trail 15–34, contact 30, recovery 42 and existing HUD/zoom/damage contracts are
unchanged. The movement solver uses a sampled scythe socket to choose a target
position; `[-230,-180]` is an existing estimated tip, not verified blade contact.
Other catalog attacks, legacy fallback and shared ash defeat remain unchanged.

The rider's scythe-side arm moves; the scythe remains parented to the hand and
has no independent rotation. Root, horse body and rider torso have no local
tracks; two whole-leg cutouts, neck/head, mane, tail and cloak move modestly.
There are no articulated leg joints: a convincing gallop, hoof grounding and
no sliding are not guaranteed. A local rest-pose alpha audit found no
parent-child overlap within 30 pixels of several configured pivots (horse legs,
neck, rider and grip). Pivots can be offset from actual seams; it neither
proves a gap nor continuity. No art/rig repair was made. Inspect both facings,
seams, foot placement, weapon contact and landing/return on PC.

## Effects and verification
Existing pale gallop streaks, charge and impact remain. The Aether-only gallop
trail now samples the actual actor `feet` presentation position, not a separate
linear interpolation toward the target; the anchor's alignment to drawn hooves
and floor is unverified. New pale scythe-socket arcs and hoof-area motes are
scoped to Cavalier Aether and sampled on the attack clock. Effects do not deal
damage. The target is set from the weapon's strike height; placement may differ
from the visible contact due to the estimated tip and must be visually tested.

Static checks cover separation, preserved clips, timings, scoped effects,
contact/movement contracts and hierarchy; they cannot validate engine playback,
seams, real contact, HUD/zoom, floor alignment or interruptions. No Godot,
headless engine or screenshots were run. PC review must include both facings,
approach, target contact, return, one damage event, attack interruption, shared
ash defeat and revival.
