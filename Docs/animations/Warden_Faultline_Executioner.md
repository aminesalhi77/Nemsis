# Wolfskin Warden — Faultline Executioner

## Intent and reference
The existing Epic human warrior's Terra attack is a grounded broadsword cut:
brace, approach, drive through the target, follow through and return. His
catalog has exactly three named gene attacks (Terra, Umbra and Aether). An old
Prism clip remains in the rig but is not added as a fourth catalog button.
The MGG Animator skill was reread. Its inspected source illustrates nested pose,
transport and VFX coordination, but no comparable warrior attack playback was
observed. These poses and procedural effects are original; MyCreativeFX
redistribution terms remain unverified and no third-party assets were used.

## Sequence and rig
The separate `Animations/attack_terra.json` lasts 56 frames at 24 fps. Frames
0–12 brace, frame 12 starts the director's melee approach, frame 20 releases
the cut, frame 22 is contact, and frame 32 starts the return to the home slot;
the pose settles by frame 56. AttackDirector owns the single contact signal,
while the combat controller handles damage and HUD/camera presentation.
The sword remains parented to hand → forearm → upper arm → torso; the wolf cowl
follows the head. Root, hip, legs, boots, cowl and sword have no independent
tracks; the entire fighter is translated by melee choreography. Pelt and hair
lag the main action. Existing shared ash defeat and other moves are unchanged.

The prior rest-pivot alpha audit found no overlap near several configured joints,
including neck, cowl, pelt and sword grip. Pivots can differ from seams, so the
warning is not conclusive, but it certainly does not prove continuity in motion.
Torso and hip are separate root children, and the striking arm moves significantly.
PC review must check the waist, neck, pelt, cowl, grip, blade-to-target contact,
footing during translation and both facings. Repair the rig/art if joints open.

## Effects and verification
Identity- and move-scoped VFX adds earthy blade charge, a floor ring, streaked
stone-colored slash and a rock/dust/fragment target burst at contact. The
existing generic blade sweep and Terra impact remain as supporting layers; all
packets sample the attack clock and have no gameplay effects. Static checks
cover the split resource, timing, attack selection, identity guard, parentage,
planted local tracks and unchanged other clips. No Godot, headless execution or
screenshots were used. The PC review must also assess camera/HUD, contact timing,
interruptions, effect clarity, damage and whether the pose is expressive enough.
