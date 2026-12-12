# Dread Cavalier — Reaper's Eclipse (Umbra)

## Intent and reference
The skeletal mounted rider draws back the scythe and sends a violet eclipse
across the arena. It is a ranged Umbra catalog attack, not a mounted melee dash.
The MGG Animator skill was reread: inspected viewer source illustrates nested
transforms, transport and timed effects, but no comparable mounted attack
playback was observed. Choreography and new procedural effects are original;
no MGG or MyCreativeFX assets were used, and MyCreativeFX game redistribution
terms remain unverified.

## Motion and integration
The dedicated `Animations/attack_umbra.json` is 60 frames at 24 fps. Frames
0–17 wind up; frame 18 releases; frame 30 reaches the target and the existing
director sends one contact; frames 30–60 follow through and settle. The horse
stays at its home position because delivery is ranged. Root, horse body and leg
tracks stay at rest; the scythe is not independently rotated and follows its
existing rider arm → hand → weapon chain. The other attacks, inline legacy
fallback, HUD/camera, damage handling and shared inherited ash defeat remain
unchanged.

The existing scythe-tip socket `[-230,-180]` is an estimate relative to the
weapon joint; the visible blade contact and emitter position are not validated.
The parent-child alpha audit found no overlap within 30 pixels of several
configured rider, shoulder, grip and horse pivots. Pivots can be offset from
seams, so this does not prove a gap or continuity. Restrained animation and seam
supports do not repair missing overlap. Review both facings, weapon grip, rider
seat and horse anatomy in motion; repair art/rig if disconnected.

## VFX and verification
The existing Umbra charge, crescent-like stream, smoke and target burst remain.
New eclipse-specific broken arcs follow the advancing stream endpoint, and a
brief violet release ring with motes expands around the attacker's existing
`feet` presentation anchor (`actor.global_position`). Its alignment with drawn
hooves/floor is unverified. The defender burst is at the torso-height aim point,
not a target floor anchor. Effects are clock-sampled and do not deal damage.

Static checks cover separate registration, other clips, timing, identity/gene
scope, hierarchy and single-contact/ranged contracts. They cannot prove runtime,
visual contact, continuity, floor placement, HUD behavior or rendering. No
Godot, headless engine or screenshots were run. On PC review both facings,
attack interruption, damage timing, target effects, return to idle, shared
ash defeat and revival.
