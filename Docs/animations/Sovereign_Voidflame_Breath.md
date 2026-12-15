# Crystalline Sovereign — Voidflame Breath

## Purpose and reference
This is the existing Sovereign's Umbra ranged attack, not a new mutant or the
separate Ember Serpent. The armored dragon inhales, projects sustained dark
flame, and recovers without approaching. The MGG Animator skill was reread:
inspected source demonstrates coordinated nested poses, socket effects and attack
transport. No comparable dragon breath was observed in playback; the motion and
procedural effects here are original, not copied or a claim of visual fidelity.
MyCreativeFX game redistribution terms are unverified; none of its assets were
used.

## Motion and rig
`Animations/attack_umbra.json` is a separate 72-frame 24-fps clip. Frames 0–21
brace and inhale; release is 24; the flame arrives and the director's single
contact signal occurs at 34; sustain ends at 46; recovery finishes at 72. The
head is parented to torso, jaw to head; the tip is the existing head socket at
[-108, -45] in local coordinates. The sword and leg hierarchy have no new motion
tracks. Ranged MoveChoreography stays at home. AttackDirector manages contact,
completion, interrupt cleanup and combat camera/HUD behavior remains external.

The existing alpha audit found no overlap near the jaw and tail pivots; shoulder
and sword grip also require attention. Joint rotations are restrained, but a
numerical alpha warning is neither proof of a gap nor proof of connectivity.
Actual movement could still expose gaps or cause intersections. Review head,
jaw, neck, tail, sword and both facings in PC playback; repair art/rig if needed.
In particular verify that the existing head-local muzzle really sits at the
moving mouth, because no visual or runtime test has been performed.

## Native voidflame prototype — PC review pending
The user-approved direction is a continuously deforming dark-violet breath,
with a brighter inner flow, curling motes and a brief contact flare. This attack
alone now uses `sovereign_voidflame.c/.h` for bounded native phase timing,
`sovereign_voidflame_node.cpp/.h` for Godot binding, and the dedicated bounded
GPU shader `SovereignVoidflame.gdshader` for the animated field. GDScript
passes the authored presentation time, mouth socket and target to the shader.
The old composer and generic contact visual are no longer stacked on this
attack; snapshots remain in `Backups/SovereignVoidflame_PreNative/`.

Release 24, contact 34 and sustain 46 are taken from the authored clip. No
rig, damage, attack events, hit count, delivery or other mutant is changed.
The moving head-local mouth anchor needs visual verification on both sides.
The field uses one bounded shader pass and skips a secondary noise sample on
mobile feature-tagged builds; this is not a performance or device guarantee.

C timing/bounds and C/C++ linkage checks, Linux native builds, eager library
loading and static GDScript checks are offline only. The shader has not been
compiled in Godot, and actual 1440p visual quality, mirroring, mouth/target
placement, effects toggle, cancellation, combat contact and performance remain
unverified. Back up saves before the studio because project autoloads may save.
Run `Scenes/Dev/SovereignStudio.tscn` and choose UMBRA / Voidflame Breath.

## Flame and visual-shake refinement — awaiting PC review
The user rejected the initial native prototype as insufficiently flame-like and
asked for shaking. The shader now uses multiple advected noise scales for
moving curls, flame-edge breakup, internal hot pockets and a subtle deterministic
visual tremor. The tremor affects the flame itself, fading in away from the mouth;
it does not move the actor, target, camera, or gameplay hit. The initial shader
is preserved in `Backups/SovereignVoidflame_PreRefinement/`. Mobile skips the
fine noise scale, but this is not evidence of mobile performance. Godot shader
compilation, real appearance, visual-shake intensity, GPU cost and mouth/impact
alignment remain unverified and require user PC testing. Native source and ABI
were not changed for this revision.

## HD detail refinement — awaiting PC review
The user liked the flame motion and requested a more HD look. The existing
flow, visual tremor, silhouette, timing and anchors remain in place; the shader
adds a fine independently moving noise scale, subtle hot filaments, interior
color variation and short ember tails. The extra noise scale is omitted on the
mobile detail path; the other detail still has a cost. PR 143's user-liked
shader is backed up in `Backups/SovereignVoidflame_Approved143/`. This is
procedural detail, not proof of 1440p visual quality or performance: Godot
shader compilation, both facings and GPU cost need PC/device testing.
