# Skeleton King — Crowned Recoil (hurt)

## Intent and reference
The skeletal monarch absorbs a hit without dropping his staff or collapsing;
his head and free arm jolt and the heavy cape follows before settling. The MGG
animation skill was reread. The inspected viewer source shows separate clips,
nested transforms and timed effects, but no comparable king hurt playback was
observed. Motion and procedural effects are original; no MGG or MyCreativeFX
assets were used, and MyCreativeFX redistribution terms remain unverified.

## Motion and rig
The separate `Animations/hurt.json` is 22 frames at 24 fps, non-looping. Frames
0–4 recoil, 4–11 follow through and counter, and 11–22 settle. Root, torso,
legs and staff-side chain remain at rest locally. The crown follows the head and
the free hand follows its parent arm; head, free arm and two cape cutouts rotate
at most five degrees. Idle, personality, attacks, legacy fallback and inherited
shared ash defeat remain unchanged.

The previous local alpha audit found no direct parent-child overlap within 30
pixels of several head, crown, arm, shoulder, hand, staff and cape pivots. A
pivot can be away from its seam and seam overlays were not measured; this does
not prove a gap or continuity. Small motion does not repair the artwork. No
art/rig repair was made. Review crown, neck, shoulders, elbow, grip, hips and
cape in both facings on PC; repair as needed.

## Effects and testing
The existing head-hit sparks remain. A cosmetic hurt-only violet and gold armor
ripple is sampled behind the body. Its position is estimated from master size,
not the actual hit point, and may be obscured. It never applies damage. Rapid
successive hits may not restart the hurt state and need PC testing.

Static checks cover registration, preserved clips, scope, timings, hierarchy
and shared defeat; they cannot establish runtime, visual continuity or effect
placement. No Godot, headless engine or screenshots were run. On PC test both
facings, repeated hits, interruptions, return to idle, shared ash defeat and
revival.
