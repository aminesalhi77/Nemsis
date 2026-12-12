# Shared mutant ash defeat

All identities built by `MutantRig` use the same 48-frame, 24-fps timeline in
`Assets/Mutants/Shared/AshDefeat.json`. Legacy individual defeat clips and debris
files remain as historical data, but the live rig overrides the defeat clip.
This is original work informed by the user's description of MGG, not copied MGG
animation data. We have not viewed or measured a specific reference clip.

- Frames 0–5: a short body pop; 5–14: the control root returns to neutral.
- At 0.22 seconds: a small grey flash and a bounded cloud of 96 grey ash pieces
  expand from an approximate ellipse in the actor's own bounds.
- At 0.22–0.72 seconds: the visible body darkens and fades. Ash drifts, falls
  toward the floor and fades near the end of the two-second timeline.
- No existing body-part sprite is thrown as debris. The ash pieces are original
  geometric particles, **not a pixel-accurate shattering of the silhouette**;
  the body darkens rather than using a true grayscale dissolve shader.
- All parts of the sequence use elapsed animation time. A fixed seed ensures
  stable results for the same dimensions and time. Other identity-specific
  ambient/defeat effects are suppressed while the shared effect runs.
- The live rig saves direct visual children’s tint and visibility and restores
  them on reset/revival. Crow Reactor's continuous surface is handled as a body
  visual, instead of attempting to split its hidden cutout pieces. Existing
  combat completion barriers still wait for the shared clip to finish.

Static checks cover registry paths and the wiring only. A separate Godot test
covers representative cutout and continuous-surface rigs, but is not executed
here. On PC, review actual look and timing, ash size/density at battle scale,
forward/backward scrub, both facings, stacked/overlapping combatants, special
materials and glow layers, large time steps, KO result timing and revival.
