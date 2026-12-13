# Opt-in ranged VFX

Five original reusable effects are available to attack motion specs via `vfx_style`: `ranged_fire`, `ranged_staff`, `ranged_ice`, `ranged_lightning`, and `ranged_earth`. Set one on a motion with `delivery` set to `ranged` (or `ground_wave` for a ground attack). Existing styles are unchanged; no current motion is reassigned. The presentation uses the motion's existing socket, release, impact, fps and target. Damage and attack timing are untouched.

The cast sigil appears before release, the selected texture travels from the socket to the target until impact, and a short impact fades afterward. These are textured, time-sampled effects, not frame-by-frame animations. Source art is retained in `Assets/VFX/Source`; runtime transparent textures are in `Assets/VFX/Attacks`. Visual playback and engine import remain to be reviewed in Godot.
