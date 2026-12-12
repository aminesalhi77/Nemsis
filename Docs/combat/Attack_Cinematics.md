# Attack cinematics

Combat presentation only; no attack timing, gene rules or damage values are
changed. Authored melee and leap use the existing director's approach/retreat;
ranged and ground waves stay at home. The legacy melee fallback now approaches
to an estimated visual-height-based stand-off without a fixed 120-pixel cap.
Its floor row is preserved. Contact and fallback pose alignment need PC review.

During attacks, the existing HUD hide remains. The camera smoothly frames the
fighters with 1.22× zoom for melee/leap and 1.08× for distant attacks, bounded
to the viewport, then returns to its previous neutral zoom and viewport center.
The tween is replaced rather than stacked when the state changes. Camera shake
remains independent. Position and zoom are presentation only.

Only explicitly tagged, sufficiently colored additive glow packets from the
active authored VFX drive lighting. The strongest packet gives its actual
color, position and size. While it is visible, a sampled world PointLight2D
illuminates nearby world canvas items; the separate background canvas and floor
are gently darkened and color-tinted. With no colored glow, they return to
their captured colors. The HUD is not tinted. Legacy attacks without tagged
VFX do not trigger colored arena lighting. Lighting fades in/out and resets on
completion; it does not affect damage. Different additive effects use their
actual emitted glow, not a blanket gene tint. The light pool is cosmetic; this
is not physically accurate global illumination.

Static checks and GDScript parsing cannot verify renderer behavior or visual
quality. Godot/headless/screenshot execution was not run per user instruction.
On PC test close and distant attacks for both sides, multiple formations,
legacy fallback, first/last attack, pause/speed, interrupt and defeat; verify
camera framing, return, background/floor tint and point-light positioning,
HUD readability and restoration on phone and desktop aspect ratios. If the
light or tint clips, obscures action, or the contact spacing looks wrong,
adjust the relevant values after visual review.
