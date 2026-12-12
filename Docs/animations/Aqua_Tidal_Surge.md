# Aqua — Tidal Surge (Aqua ranged attack)

## Intent and reference
Aqua directs its water orb toward the opponent and releases a broad cresting
surge while staying at home. The MGG animation skill was reread. Inspected
viewer source illustrates nested poses, attack transport and timed effects,
but comparable Aqua attack playback was not observed. Motion and procedural
VFX are original. No MGG or MyCreativeFX assets were used; MyCreativeFX game
redistribution terms remain unverified.

## Motion and combat
The dedicated `Animations/attack_aqua.json` is 48 frames at 24 fps. Frames
0–15 gather, release occurs at 16, the wave reaches the target and the
director sends one contact at 25, sustain ends at 30 and remaining frames
settle. Ranged delivery keeps the actor at home. Root, torso and legs remain
fixed locally; head, gills, orb-bearing arm, orb and tail counter. Orb is
parented to arm_l. Idle, personality, hurt, inline legacy fallback, HUD/camera
and shared ash timeline remain unchanged.

The sampled `orb` socket `[0,0]` follows the orb joint but its visual center
and aiming alignment are not verified. The attacker feet anchor is an estimate;
ranged targets are torso-height, not defender floor. A prior rest alpha audit
found no direct parent-child overlap near head, gill and arm pivots. Pivots may
be away from seams and overlays were not measured; this neither proves gaps
nor continuity. No artwork or rig repair was made. Check both facings, gills,
neck, arms, waist, tail and orb on PC; repair if needed.

## Effects and verification
Existing Aqua charge, surge and target impact remain. A cyan release ripple is
drawn at the attacker feet anchor; curved foam crests and droplets follow the
advancing wave endpoint. New effects require Aqua identity and
`aqua_tidal_surge` style, leaving the legacy fallback and Diver unchanged. They
are cosmetic and do not deal damage. Wave endpoint is sampled interpolation,
not an independently simulated projectile or a defender-floor effect.

Static checks cover separation, preserved clips, VFX scope, timing, hierarchy
and ranged/single-contact contracts, not runtime or visuals. No Godot,
headless engine or screenshots were run. PC review should include both facings,
seams, orb socket, floor, wave direction and contact, HUD/zoom, interruptions,
return to idle, shared ash defeat and revival.
