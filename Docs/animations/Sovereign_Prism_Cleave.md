# Crystalline Sovereign — Sovereign’s Cleave

## Identity, reference and design
The existing armored dragon delivers a Prism sword cleave, closing the distance
before contact and withdrawing afterwards. MGG Animator's inspected source
informed the separate poses, movement clock, weapon socket and effect layers; no
specific dragon attack playback was observed. The choreography and procedural
crystal VFX are original and contain no third-party assets. MyCreativeFX terms
for game redistribution remain unverified, so none of its assets are used.

## Rig and timing
`Animations/attack_prism.json` is the sole edited animation: 56 frames at 24 fps,
with release/contact at frame 24, approach starting at 14, sword trail on 19–30,
and return beginning at 34. There is no root, hip, leg, boot or independent sword
track: the blade stays attached to hand → forearm → upper arm → shoulder → torso.
Frames 0–14 brace and draw back, 14–24 accelerate through a strike, 24–34 follow
through, and 34–56 settle while the director returns the actor. The separate
legacy generic `attack` and other gene attacks remain untouched. The melee
MoveChoreography moves the whole actor, not the bones, to the target's contact
position and home. AttackDirector owns the single contact signal; VFX do not
apply damage. Arena camera/HUD handling continues through the combat controller.

The left shoulder, grip and tail have no measured parent/child alpha overlap
near some configured pivots; offsets mean this is not conclusive. Tail movement
is limited and the sword has no independent track, but no visual continuity is
claimed. The vigorous arm rotation, shoulder silhouette, grip and tail must be
reviewed at every phase and both facings on PC. Repair rig/art if gaps appear.

## Native cleave prototype — PC review pending
The previous library melee and its extra melee phase are preserved as snapshots
in `Backups/SovereignCleave_PreNative/`. The live Sovereign Prism attack uses a
dedicated C simulation and C++ Node2D renderer in `Native/CampaignFX/src/`.
It samples the existing attack presentation clock, real sword tip and target;
its animated facets, crescent, brief impact, fractured panes and shards are
presentation only. The director's contact signal, damage, poses and movement
are unchanged. The normal weapon trail remains independent.

Native debug/release builds, C phase/bounds tests, mixed C/C++ linkage and Linux
dynamic loading were checked offline. Godot runtime, both facings, sword socket,
VFX toggle, actual contact, interruption, performance and appearance have not
been verified. Test the Sovereign Studio or real combat on PC; back up saves
because developer scenes still load project autoloads. Rebuild the native
library after pulling. This is a prototype awaiting user visual review.

## Shader-assisted cinematic revision — awaiting PC review
The first native prototype was judged too basic. User-supplied Terraria-mod
screenshots showed broad, luminous forms, strong local contrast and layered
glow; they were still images, not observed motion. This revision uses two
bounded Godot canvas shaders for a flowing prismatic sweep, soft energy and a
local contrast pocket, plus native C/C++ impact rays and animated shards. The
previous prototype is preserved in `Backups/SovereignCleave_PreCinematic/`.
Only this attack is changed; all timing and gameplay remain as before.

No ray tracing, screen texture or global glow is required. On platforms tagged
mobile, the energy shader skips one noise sample; this is not a performance
guarantee. Output is procedural and targets 2560×1440 without a low-resolution
source texture, but actual shader compilation, timing, readability, visual
quality, both facings and performance (including MX330 and phones) still need
testing. No Godot runtime or screenshot was used here.

## Less geometric refinement — PC review pending
The user requested a richer appearance and less of the flat geometric look,
with particular care for lag and errors. The newer prototype uses a bounded
procedural energy shader and a small sword-charge shader. The native C phase
simulation is exposed by C++ to synchronize them with the authored contact
clock. The prior shader-assisted version is preserved under
`Backups/SovereignCleave_PreRefinement/`. No global screen capture, bloom, ray
tracing or gameplay changes are involved. The rendering still uses Godot's 2D
canvas-item shader pipeline; the visual content is animated GPU shading, not a
static image or a promise of 3D rendering.

To limit cost, the target-area energy and local darkening share one bounded
shader pass, only shown while active; the charge uses a separate smaller pass.
Mobile feature-tagged builds use a smaller effect area and skip one noise
sample. This is a design precaution, not evidence of speed, quality or device
compatibility. Native builds and offline tests do not compile these Godot
shaders or verify visual quality, frame time, 1440p or Android behavior. Rebuild
the native library, then test the Sovereign studio, both facings, VFX toggle,
interruptions and actual combat on PC; profile phones separately later.

## Enhancement of the user-liked version — PC review pending
The user liked the PR 140 version and requested three limited improvements:
flowing internal refractions, a tighter contact flash with a few bright crystal
flecks, and fine outward spark tails. The prior version is preserved under
`Backups/SovereignCleave_Approved140/`. These changes stay inside the existing
bounded shader pass and preserve its palette, sweep silhouette, native phase
clock, attack timing and gameplay. No native library rebuild is required when
updating from PR 140's already-built library. Shader compilation, real visual
quality, flash intensity, and performance on PC and phones remain unverified.
