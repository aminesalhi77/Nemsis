# Terra — Faultline Slam (Terra ground wave)

## Intent and reference
Terra braces and drives its heavy fist while a line of stone teeth erupts
toward the defender. The actor remains at home; the wave travels. The MGG
animation skill was reread. Inspected viewer source illustrates nested poses,
transport and timed effects, but comparable Terra attack playback was not
observed. Motion and procedural effects are original. No MGG or MyCreativeFX
assets were used; MyCreativeFX game redistribution terms remain unverified.

## Motion and combat
The dedicated `Animations/attack_terra.json` is 52 frames at 24 fps. Frames
0–14 gather, release occurs at 15, the wave reaches the defender ground point
and the director sends one contact at 24, sustain ends at 27, and remaining
frames settle. Root, torso, shoulders and legs stay fixed locally; head, arm,
fist and tail counter. The fist follows arm and shoulder. The wave begins at
the actor home anchor, not a sampled fist-floor contact; no physical strike is
claimed. Idle, personality, hurt, legacy fallback, HUD/camera and shared ash
timeline remain unchanged.

A prior alpha audit found no direct parent-child overlap near head, shoulder,
arm and fist pivots. Pivots may be away from seams and overlays were not
measured; this neither proves gaps nor continuity. No artwork or rig repair
was made. Review both facings, neck, shoulders, elbows, wrists, waist, tail,
feet and ground alignment on PC; repair if needed.

## Effects and verification
Existing ground cracks, faultline rocks, dust and target impact remain.
Crystal-tipped stone outlines and chips appear sequentially as wave segments
arrive. They require Terra identity and `terra_faultline_slam` style, leaving
the legacy fallback unchanged. The home and defender ground anchors and floor
plane are not visually verified. Effects are cosmetic and deal no damage.

Static checks cover split registration, preserved clips, scoped timed effects,
hierarchy and ground-wave/single-contact contracts, not runtime or visuals.
No Godot, headless engine or screenshots were run. PC review should include
both facings, wave direction and floor, seams, HUD/zoom, damage timing,
interruption, return to idle, shared ash defeat and revival.
