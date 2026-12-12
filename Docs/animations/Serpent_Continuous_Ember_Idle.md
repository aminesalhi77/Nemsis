# Ember Serpent — Continuous Ember Coil idle

## Intent and reference
The existing side-facing, dark-orange-flamed Chinese-style dragon should remain
active around itself, not face into the camera. Its prior rig slices the long
body into narrow separate images; the user reported parts appearing stuck when
slicing. Rest-pose alpha reconstruction is not proof of moving continuity. The
MGG Animator skill was reread. Inspected viewer source shows nested poses and
separate timed effects, but no comparable dragon playback was observed. This
idle and its procedural effects are original; no MGG or MyCreativeFX assets
were used, and MyCreativeFX game redistribution remains unverified.

## Idle and rig
`Animations/idle.json` is a 192-frame / 24 fps loop with a phase-shifted wave
through body controls, neck, tail and limbs. Body 3, tail and neck rotations feed
a bounded inverse-UV shader on a single master-image surface, visible in idle, the personality flex and the subsequently rebuilt Pyro, Umbra, Aether and Terra attacks and hurt. It remains horizontally side-facing; the wave is a 2D deformation, not
a real coiling, 3D rotation, gait or independent articulated limbs. The control
rig still exists; it does not guarantee body-space contacts or match every
texture displacement. Idle-only surface hides the old cutout art and its
attached embers. A separate original ember field and low broken amber heat arcs
sit behind the image and sample the same 8-second loop.

Outside idle, flex, hurt and the four catalog attacks the old cutout renderer and existing non-idle clips remain. That
means the changeover may pop, and those other animations can still show the
reported seams. Shared ash defeat remains inherited and uses the existing
non-idle art. The four catalog attacks have surface-mapped jaw sockets; Terra’s wave begins at the home anchor, not the jaw. Flex uses its own mapped cinder.

## Verification and limitations
Offline checks compare every non-idle clip with the prior version, check loop,
preload, surface/field routing and sampled shader-map Jacobians; they cannot
verify shader compilation, filtering, seams, silhouette, effects, grounding or
runtime transitions. No Godot, headless engine or screenshots were run.
Review both facings, whether the wave is visible enough and looks like an alive
dragon (not a stretching painting), the feet and flames, switching into
flex/attacks/hurt, shared defeat and revival on PC. Surface sampling near image
edges can clip; transitions and idle random interruptions need particular care.
