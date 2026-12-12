# Crystalline Sovereign — Sovereign’s Cleave

## Identity, reference and design
The existing armored dragon delivers a Prism sword cleave, closing the distance
before contact and withdrawing afterwards. MGG Animator's inspected source
informed the separate poses, movement clock, weapon socket and effect layers; no
specific dragon attack playback was observed. The choreography and procedural
crystal VFX are original and contain no third-party assets. MyCreativeFX terms
for game redistribution remain unverified, so none of its assets are used.

## Rig and timing
`Animations/attack_prism.json` is the sole edited animation: 56 frames at 24 fps,
with release/contact at frame 24, approach starting at 14, sword trail on 19–30,
and return beginning at 34. There is no root, hip, leg, boot or independent sword
track: the blade stays attached to hand → forearm → upper arm → shoulder → torso.
Frames 0–14 brace and draw back, 14–24 accelerate through a strike, 24–34 follow
through, and 34–56 settle while the director returns the actor. The separate
legacy generic `attack` and other gene attacks remain untouched. The melee
MoveChoreography moves the whole actor, not the bones, to the target's contact
position and home. AttackDirector owns the single contact signal; VFX do not
apply damage. Arena camera/HUD handling continues through the combat controller.

The left shoulder, grip and tail have no measured parent/child alpha overlap
near some configured pivots; offsets mean this is not conclusive. Tail movement
is limited and the sword has no independent track, but no visual continuity is
claimed. The vigorous arm rotation, shoulder silhouette, grip and tail must be
reviewed at every phase and both facings on PC. Repair rig/art if gaps appear.

## Effects
The existing sampled sword trail is supplemented only for the Sovereign's
`sovereign_prism_cleave`: orbiting faceted blade charge, a brief broken floor
sigil, bright streaks at the moving blade, then a violet-white fractured expanding
ring and sixteen flying crystal particles at the target at contact. Everything
is deterministic, uses AttackVFXComposer's shared sampled clock, and disappears
with the attack effect on cancellation/completion; no effect changes gameplay.

Static tests check timing, scope, pose boundaries, planted tracks, effect gating,
other clips and impact wiring. No Godot run, screenshot, rendered silhouette,
particle readability or actual combat timing has been verified. On PC review
both sides, target contact, camera/HUD, movement distance, interrupt cleanup,
sword trail, joint seams and whether VFX overwhelm the target.
