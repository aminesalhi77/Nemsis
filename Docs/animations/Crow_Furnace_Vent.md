# Crow Reactor — Furnace Vent (Pyro)

## Identity and evidence
Crow Reactor is the existing crow-headed mechanic with a green reactor. This
ranged attack coils against pressure, opens the right claw and vents a broad
orange-and-green furnace plume. The MGG Animator skill was reread; inspected
viewer source illustrates synchronized poses and separate timed effects, not
proof of how a comparable attack looks. No comparable playback was observed.
This performance and procedural VFX are original. No MGG or MyCreativeFX
assets were incorporated; MyCreativeFX game redistribution remains unverified.

## Motion and integration
`Animations/attack_pyro.json` is 108 frames at 24 fps. Frames 0–29 coil and
charge, frame 30 releases, frame 48 triggers the director's single contact,
frame 64 ends sustain, and frames 64–108 recoil and settle. Ranged delivery
stays at home. The mapped right-claw socket, selected gene, damage and camera/HUD
flow remain unchanged. Other clips, legacy attack, and shared defeat are intact.

Root and leg tracks stay at rest; torso, head, pack, arms and claws lag through
the pressure and release. Visible pixels remain one UV-warped image, not actual
articulated limbs. The surface was called better, not fully approved. Static
warp/mapper checks cannot prove joined silhouette, stable feet or claw contact.

## Effects and verification
The existing scoped furnace charge, plume and target burst remain. At release,
three flattened orange/green pressure rings and sparks expand around the
existing attacker `feet` presentation anchor (`actor.global_position`). This
is an arena effect near the attacker, but whether that anchor matches the drawn
feet/floor requires PC review; no defender ground anchor was added. All effects
sample the same clock and add no damage. Target impact remains torso-centered.

Static checks cover split clip registration, other clips, timing, identity scope,
attacker anchor and sampled surface warp; they are not runtime or visual tests.
No Godot, headless engine or screenshots were used. Review both facings, foot
ring placement, socket origin, silhouette, plume, target impact, HUD/zoom,
interruption, one damage event, return to idle and shared defeat on PC.
