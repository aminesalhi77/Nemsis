# Crow Reactor — pressurized watch idle

## Intent and reference
The existing crow-headed mechanic watches from a hunched, weighted stance while
his green reactor pack rises and shifts. A delayed head scan and unequal arm/
claw movements lead into a pressure brace, then settle. The MGG Animator skill
was reread: its inspected source illustrates nested animation and timed effects,
but no comparable crow mechanic idle playback was observed. This is original
motion and procedural VFX, not a recreation. No third-party assets were used;
MyCreativeFX redistribution terms remain unverified.

## Renderer and 12-second sequence
`Animations/idle.json` is a separate 288-frame / 24-fps loop, with 25 linear
keys. Around 0–72 frames the head scans while the left arm and claw follow;
72–144 the head returns and the right arm shifts; 144–192 the pack and torso
brace; 192–240 pressure settles and the head comes back; 240–288 returns to the
first pose. Leg and root tracks remain at rest. The surface shader deforms one
complete image, driven by torso, head, pack, arm + forearm and claw rotations;
this is a **localized UV deformation**, not a literal articulated head turn.
The hidden cutout nodes still provide control skeleton and attachment inputs.
The continuous surface, UV mapper, joints and art are unchanged.

Existing tank, core and eye effects use mapped coordinates. The idle vent is
now sampled on idle elapsed time so its existing 6.85–9.25-second pressure beat
follows this idle's 144–240-frame brace. Core/eye and non-idle effects retain
the continuous reactor clock. Auto-flex can interrupt idle after 4–9 seconds,
so the full vent beat is not guaranteed to play; resuming idle starts a new
cycle. `CrowIdleField.gd` adds three broad broken green floor rings and eight
rising sparks behind the continuous surface, visible only during idle. The
shared ash defeat still suppresses idle and mapped ambient effects.

## Verification and caveats
Static tests validate the split clip and registry, deterministic effects, other
clips and non-idle settings unchanged, continuous surface wiring and sampled
warp Jacobian / attachment mapping. The old Crow-specific defeat clip remains
archival; live defeat uses shared ash, and the preexisting guard was updated to
reflect that. The sampled UV test catches some local folding but cannot prove
visual quality, pixel connectivity, exact mapped positions, leg grounding or
rendering. User previously called the continuous surface better, not fully
approved. On PC review the entire cycle and both facings, leg/ground behavior,
reactor/eye/vent anchors, field layering, idle interruptions, shared defeat and
revival. No Godot, headless engine or screenshots were run.
