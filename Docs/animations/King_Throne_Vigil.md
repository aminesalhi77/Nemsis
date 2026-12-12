# Skeleton King — Throne Vigil (idle)

## Identity and reference
A crowned skeletal monarch stands with a planted staff and heavy armor. His head
slowly surveys while the torn cape lags in the spectral air; the movement is
restrained and regal rather than a living breathing loop. The MGG animation
skill was reread. The inspected viewer source demonstrates nested transforms,
interpolation and separately timed effects, but no comparable Skeleton King
idle playback was observed. Motion and procedural effects are original; no MGG
or MyCreativeFX assets were used and MyCreativeFX game redistribution terms
remain unverified.

## Motion and rig
The separate `Animations/idle.json` loops over 192 frames at 24 fps (8 s),
with matching endpoints and staggered head, cape and cape-right rotation. The
crown inherits the head; root, torso, legs, shoulders, hands and staff remain
at rest. Staff stays parented to the left hand; no independent weapon motion
is introduced. Existing eye/staff ambience remains. Personality, attacks,
hurt, legacy fallback and inherited shared ash defeat are unchanged.

The existing art uses cutouts and seam overlays. A local rest-pose alpha audit
within 30 pixels of configured pivots found zero direct parent/child overlap
for head, crown, shoulders, arms, hands, staff and cape. Pivots can lie away
from seams and overlays were not included, so this neither proves a gap nor
continuity. Small angles cannot repair artwork; no art or pivot repair was
made. Review crown, neck, shoulders, wrists, staff grip, hips and cape in both
facings on PC; correct art/rig as necessary.

## Effects and limitations
An idle-only violet broken ground sigil and wisps are sampled from the idle
clock behind the figure. The floor is estimated from the actor origin, not a
verified foot-contact plane; the staff and eye effects continue independently.
The normal random flex may interrupt the eight-second idle. Static tests cover
split registration, looping endpoints, planted controls, identity/state scope,
preserved animations and shared defeat, not runtime or visual quality. No
Godot, headless engine or screenshots were run. On PC review both facings,
ground placement, loop, interruption, seams, defeat and revival.
