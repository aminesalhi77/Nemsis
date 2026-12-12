# Dread Cavalier — Hellfire Reaping (Pyro)

## Intent and reference
The mounted skeletal rider casts a burning reaping wave without advancing.
Orange embers contrast with the existing violet stream and distinguish the
Pyro attack from Reaper's Eclipse. The MGG animation skill was reread; public
viewer source suggests coordinating nested transforms and timed effects, but no
comparable mounted Pyro playback was observed. Motion and procedural effects
are original; no MGG or MyCreativeFX assets were used, and MyCreativeFX game
redistribution terms have not been verified.

## Timing and rig
`Animations/attack_pyro.json` is 60 frames at 24 fps. Windup runs 0–17,
release is 18, damage contact is 30, sustain ends at 34, and the remaining
frames settle. Existing ranged choreography stays at home. Root, horse body and
leg tracks are at rest; the scythe arm drives the weapon through the existing
arm → hand → scythe hierarchy, with delayed head, mane, tail and cloak movement.
The weapon has no independent rotation. Other attacks, legacy fallback, camera,
HUD, gameplay contact and shared ash defeat are unchanged.

The scythe-tip socket `[-230,-180]` and the actor's feet anchor are estimates,
not confirmed blade contact or hoof/floor positions. A rest-pose local alpha
audit found no parent-child overlap near several rider, horse and grip pivots;
pivots can be offset from seams, so that neither proves a gap nor continuity.
Restrained movement does not repair artwork. Check both facings, shoulders,
seat, horse neck, grip and grounding on PC and repair if needed.

## Effects and testing
Existing Pyro crescent stream, charge and target impact remain. A short orange
release ring and embers are scoped to Cavalier Pyro at the attacker feet anchor;
orange sparks follow the advancing stream endpoint. The stream originates at the
current sampled scythe socket, whose position changes during follow-through;
the target is torso-height, not a defender-floor point. Effects are cosmetic.

Static checks verify split registration, timing, other clips, gene scoping,
parent chain and ranged/single-contact code contracts. They do not verify
runtime, visuals, actual contact or continuity. No Godot, headless engine or
screenshots were run. On PC review both facings, socket alignment, effects,
floor, HUD/zoom, damage timing, interruption, return to idle, defeat and revival.
