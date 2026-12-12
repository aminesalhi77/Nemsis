# Wolfskin Warden — Skyfall Warden

## Intent and reference
The existing Epic human warrior's Aether attack is a leap toward the target and
a descending sword cut, distinct from his grounded Terra strike. MGG Animator's
skill was reread; inspected viewer source demonstrates nested animation, attack
transport and effect timing, but no comparable warrior leap was observed. This
motion and procedural effect are original and use no third-party assets.
MyCreativeFX redistribution terms remain unverified.

## Rig, sequence and combat
The separate `Animations/attack_aether.json` is 72 frames at 24 fps. Frames
0–12 brace and raise the blade; director takeoff starts at 12, apex is 27,
release is 35, and contact is 38. Follow-through lasts to 48, when return starts;
the pose ends at 72. AttackDirector owns the single contact signal and restores
the slot. MoveChoreography moves the entire actor through the leap, aiming the
contact-frame sword socket at the target's ground contact point. Combat code
continues handling target selection, HUD/camera and damage; effects do not.

The cowl follows head → torso and sword follows hand → forearm → upper arm →
torso. Root, hip, legs, boots, cowl and sword have no independent animation
tracks, so whole-body flight comes from the director. This reduces cutout
movement but may make the jump stiff. The prior rest-pivot alpha audit flagged
neck, cowl, pelt, arm and grip; independent torso/hip can also open at the waist.
Parentage and bounded pelt motion do not prove visual continuity. On PC inspect
both facings, all seams, sword/target contact, landing footing, expressiveness and
camera framing; repair rig/art if parts separate or intersect.

## Effects and verification
Identity- and move-scoped VFX adds pale takeoff runes, rising wind streaks,
spectral blade glints and a wide landing burst with feather-like shards. Existing
blade and aerial/landing layers remain underneath. All effects sample the attack
clock, are non-gameplay and disappear with the director on completion/interruption.
Static checks verify separate registration, Epic catalog selection, timing,
parentage, leg tracks, VFX guards and unchanged other clips. They cannot validate
runtime imports, actual damage, playback, continuity, effect quality or camera.
No Godot, headless engine or screenshots were run; PC review is required.
