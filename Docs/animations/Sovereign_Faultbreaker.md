# Crystalline Sovereign — Faultbreaker

## Intent and reference
Faultbreaker is the existing armored dragon's Terra ground-wave attack. He
braces, raises the sword and drives it down, sending a mineral fracture toward
the opponent while staying at his original position. MGG Animator's inspected
viewer source informed the separation of nested animation, timed transport and
VFX; no comparable dragon ground strike was observed in playback, so this is an
original design, not a claim of MGG fidelity. No third-party assets were used;
MyCreativeFX redistribution terms have not been verified.

## Timing, rig and delivery
The editable `Animations/attack_terra.json` has 68 frames at 24 fps: frames
0–20 brace and raise, 20–28 strike, wave release at 28, target contact at 38,
and recovery through frame 68. The existing AttackDirector emits contact once;
visual code never applies damage. Ground-wave MoveChoreography stays at home.
The sword remains under hand → forearm → upper arm → shoulder → torso, with no
independent sword track. Root, hip, legs and boots remain at rest; tail rotations
are limited. A previous static overlap audit flagged left shoulder, sword grip
and tail pivots, so these precautions cannot establish visual continuity. The
existing wave originates at the actor's home ground position, not automatically
at the sampled sword tip: PC review must assess whether the slam convincingly
connects to the fracture, as well as sword grip, shoulder, tail and both facings.
Repair art/rig or presentation if gaps or implausible contact appear.

## VFX and checks
Identity- and move-scoped additions produce amber blade charge, broken floor
sigils, a flash and dust at the wave origin, timed mineral slabs and crystals
along the path, and a broad target eruption with amber fragments at contact.
Existing sword trail, ground-wave crack and earth impact remain supporting layers.
The wave samples each segment's arrival between release and contact; the target
burst is gated by contact. Effects are presentation-only and share the director
clock, disappearing on completion/interruption.

Static checks cover clip separation and loading, selected move scope, contact,
leg and sword tracks, bounded tail and untouched other animations. They do not
execute Godot or prove contact position, gameplay damage, camera/HUD behavior,
continuity, VFX clarity or appearance. On PC test both facings, contact timing,
sword-to-ground connection, camera framing, interruptions and revival. No engine,
headless run or screenshots were used for this step.
