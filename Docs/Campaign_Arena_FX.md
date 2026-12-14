# Arena I — UI effects

`Scripts/UI/CampaignArenaFX.gd` is a presentation-only transparent `Control`. The campaign map uses ambient embers, selected-level/boss rings and a fight-button glint. The effect ignores mouse input and never changes gameplay or progression.

The map also has a subtle GPU canvas shader (`Scripts/Shaders/CampaignEmberHaze.gdshader`) and a low-count CPU ash particle scene from the MIT-licensed Godot VFX Library. The copied scene, upstream revision, copyright notice and license are in `Assets/VFX/ThirdParty/GodotVFXLibrary/`. Only the self-contained ash scene was imported, not the editor plugin or upstream art assets.

An **optional** C/C++ GDExtension can compute ambient ember and selected-node spark positions. It is not active without a locally built binary and installed descriptor; otherwise the same effect falls back to GDScript. Build instructions and platform restrictions are in `Native/CampaignFX/README.md`. This is not a demonstrated performance improvement; profile it on the actual device before expanding native code.

`reduced_motion` on the effects control freezes the effect and reduces the number of procedural embers. The shader uses a zero motion speed when that option is set before the control enters the tree. There is no wired global reduced-motion setting yet; the third-party ash layer is not yet tied to such a setting.

`Scenes/UI/CampaignFXPreview.tscn` is a standalone visual review. The changes have been statically checked, and the optional extension has compiled in debug and release on Linux without starting Godot. Shader compilation, native extension loading, appearance, input, accessibility and performance have **not** been tested in Godot.
