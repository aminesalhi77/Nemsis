# Crystalline Sovereign: watchful idle

## Reference and intention

This is the existing armored, sword-bearing Crystalline Sovereign, not a new
mutant or the separate Chinese-style Ember Serpent. His idle should communicate a
controlled, watchful dragon warrior: stable boots and armor, a slower breathing
chest, a head that counterbalances, a sword that follows the hand, and a tail
whose base and tip lag one another. A broad purple crystal field and drifting
shards suggest power without covering the character's face.

MGG Animator's inspected source supports timed nested transforms and layered
effects. No specific MGG idle was viewed, so these are original poses and timing,
not a description or copy of an MGG animation. No third-party assets are used.
MyCreativeFX remains a possible future source; its redistribution terms must be
checked before using any of its assets.

## Existing rig and visible risks

The 21-part rig has torso and hip attached to root; head and shoulders follow the
torso; the left sword follows hand → forearm → upper arm → shoulder; tail tip
follows tail base → hip. The rig has existing dark joint supports for several
limb and head joints. This step does not alter the artwork, pivots, parenting,
other clips, or those existing supports.

A rest-pose pixel-overlap audit near configured joint centers found no overlapping
parent/child pixels at several locations including tail base/tip and the left
shoulder. A pivot can be offset from the visible seam, so that result alone does
not prove a gap—but it is a **warning**, not a pass for joint continuity. Keep
movements modest; on PC scrutinize neck, both shoulders, wrists/sword and both
tail joins throughout the loop and in both facings. If a real gap or intersection
appears, repair the art/rig rather than calling numeric tests visual approval.

## Motion and effects

The separate `Animations/idle.json` is a 96-frame / 16-fps (six-second) loop.
Both endpoints are the rest pose. The legs and root are unchanged, so the boot
bones stay anchored by construction. The torso shifts less than 7 master pixels
vertically; shoulders and head counter-move. The weapon is never independently
translated: it follows its hand's existing hierarchy. The tail base leads the tip,
which peaks after the base. Eight intermediate poses provide staggered changes;
linear interpolation avoids cubic overshoot. Timing and amplitudes are starting
points and require visual review.

`SovereignIdleAura.gd` samples the same rig time: three broad segmented purple
floor halos and nine rotating translucent shards behind the art. A six-second
phase closes smoothly at the loop boundary. It is visible only in idle and
immediately stops on attack, hurt, flex or the inherited shared ash defeat. It is
visual only, creates no timers or gameplay effects, and is an explicit split-clip
resource registered for exports. Its wide silhouette and mobile readability have
not been verified in-engine.

## Verification boundaries

Static checks validate the resource registration, key ordering, loop endpoints,
planted leg tracks, sword hierarchy, bounded rotations, original non-idle motion
and aura state wiring. Separate tests calculate approximate rest-pose overlap near
the joints and print warnings; they cannot validate in-motion art or occlusion.
No Godot, headless runtime or screenshots were used. On PC review seams, limb and
sword layering, idle-to-attack transitions, shared defeat cleanup, both facings,
VFX placement, collision with other fighters and legibility at arena scale.
