# PL0 — Gravebound Grasp VFX prototype

## Approved direction

The creature remains planted while energy gathers around its animated claw.
A spectral grasp travels toward the opponent, curls around the target at the
single authored contact, and dissipates in a brief flare and wisps. It is not
a floor wave or a recolor of Tombstone Tremor. The old Gravebound replacement
and changed integration files are preserved in `Backups/GraveboundGrasp_PR149`.

## Visual reasoning and unfinished work

The important silhouette is an articulated hand, not a flat beam. A moving
claw-to-target axis should establish direction; finger overlap, a believable
palm, staggered joints, translucent depth and irregular spectral breakup need
to make that silhouette readable at combat scale. Contact must feel like a
closure rather than another projectile hit. Wisps and highlights should support
that motion rather than fill the screen or obscure the defender. Current
geometry is an early set of line segments, with a single procedural wake; it
is not yet evidence of the desired finish. It needs substantial attack-specific
behavior and visual development, and PC visual iteration, before release.

## Timing and safety

The existing animation specifies 60 frames at 24 fps, release 18, contact 30,
and sustain end 34. The attack is ranged and aimed at the torso; do not replace
it with a floor impact. Effects are presentation-only and cannot add damage or
contact signals. Preserve the rig, moving claw socket, both facings, effects
toggle, cancellation, and other attacks. The native sampler consumes the
existing attack clock. The former replacement is gated out for this identity
and motion only; no gameplay code is changed.

## Verification and release gate

C sampler bounds, seeking and mixed C/C++ linkage were checked offline; Linux
debug and release libraries built and loaded eagerly. GDScript parsed offline.
These checks do not compile Godot shaders or establish runtime behavior,
visual quality, speed, mobile compatibility, or save safety. No Godot was run.
The current seven new implementation files total 311 physical lines including
comments and blank lines, far below the requested 2,000 meaningful attack-specific
implementation lines. Do not count tests, generated tables, shared integration,
comments or whitespace toward that requirement. The user requested this
prototype on main for PC review; it is not a finished implementation. Rebuild
native libraries on the test PC before review, and check both facings, authored
contact, effects toggle, cancellation, cleanup and target alignment. Back up
saves before running the project. Profile 1440p and intended mobile devices on
actual hardware rather than promising FPS.
