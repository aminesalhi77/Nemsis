# Frostbound Mage — experimental animation studies

This is an **animation study**, not a playable game mutant or a finished visual signoff. It does not replace an existing mutant and adds no Godot runtime dependency.

## Test on PC

Open `FrostboundMage_Idle_Preview.html` in a WebGL-capable browser. It is a self-contained player with pause, scrub, background and animation controls. Use the **animation dropdown at the bottom** to select `idle` or `attack_frostbolt`. Both loop for review. If a browser has cached an older copy, reload the page after pulling.

To edit the project, follow `Tools/Bone2D_SETUP.md`, open `FrostboundMage_Idle.bone2d` in the editor, switch to Animate mode, select the desired clip and press Space. The project embeds its artwork and effects. `FrostboundMage_LayerStudy.ora` contains the still seven-layer art study; it does not contain the rig or motions.

## Clips

- **Idle:** 6.4 seconds, 20 explicitly chosen channel keys for torso breathing/weight, delayed head and slow cape movement, with eased interpolation. The body pose tracks match the earlier idle; the layered art has had a color-spill cleanup.
- **Frostbolt:** 3.2 seconds, hand-specified poses and timings with eased interpolation. A guarded wind-up gathers icy light at the staff, the wizard braces and releases a projectile at about 1.05 seconds, a separate burst appears at about 1.4 seconds, then the wizard recovers. The two arms and staff share a temporary parent so they follow the same transform; the charge, projectile and impact are separate original effect images. This is a standalone visual sequence: the impact is **not** wired to combat damage or a defender.

Both clips were constructed in the editor's data format using code, not manually posed in the editor or drawn frame-by-frame. Bone 2D's offline validator accepted the project. Numerical sampling checked finite transforms, timing of the three VFX phases, and idle body transforms and framing against the earlier project. This does not establish visual quality or confirm browser/Godot playback. No Godot execution or in-game combat test was performed.

## Known visual limits

Independently generated components are arranged together. The neck/collar, shoulders and staff grip may still look disconnected or clip as they move. The magenta fringe was reduced using edge-color cleanup, but some colored edges may remain, and cleanup can alter edge colors. Review on both dark and light backgrounds. There are no separately animated eyes, beard, fingers or detailed cloth deformations. These remain prototype visuals, not a claim of MGG-quality animation.

The optional editor is pinned as a Git submodule under `Tools/Bone2D`; setup instructions are in `Tools/Bone2D_SETUP.md`. The editor and included standalone preview player are MIT-licensed. Spine runtime licensing is separate; no Spine runtime was added to Nemsis. No MGG art or animation data was copied.
