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

## VFX and verification
Identity- and move-scoped Umbra charge has inward shadow crystals and broken
floor sigils. A broad layered violet-black vapor stream travels from sampled
mouth to target, with dark smoke and faceted embers; a sustained shadow-crystal
burst and broken halo appear only from contact onward. Effects are pure sampled
clock packets and cannot deal damage. The generic voidflame stream is augmented
by unique Sovereign layers; the generic target burn is retained under the unique
impact. No timing or effect of another mutant is intentionally changed.

Static checks validate split registration, clip timings, planted tracks, bounded
jaw/tail rotations, identity/style guards, impact ordering and unchanged other
clips. They cannot confirm runtime rendering, packet quality, muzzle alignment,
visual joint continuity, actual HUD/camera behavior or gameplay damage timing.
On PC inspect both sides, target arrival/contact, interruption and revival, and
readability of the flame at combat scale. No Godot, headless engine or screenshots
were used during this step.
