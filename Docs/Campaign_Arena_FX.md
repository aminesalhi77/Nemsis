# Arena I — reusable UI effects

`Scripts/UI/CampaignArenaFX.gd` is a presentation-only transparent `Control`. It is not yet connected to a campaign screen or combat/progression.

Set the effect property to Ambient (map embers and edge warmth), Level (selected node ring), Boss (stronger ring and sparks), or Fight (edge glow and glint). Add it as a child of the relevant card/button/map overlay, use full-rect anchors, and configure its color and intensity. It ignores mouse input and clips drawing to its own area. A boss can use a red-orange tint, while a normal node uses amber. Keep labels in their own UI controls. Activate node or button layers only for appropriate unlocked/selected states; effects do not determine gameplay state.

`reduced_motion` freezes animation with fewer decorative particles; wire it to an actual game accessibility preference when such a preference exists. No global lights, other scenes or textures are altered. The effect redraws at approximately 30 Hz while visible and creates no particle nodes per frame.

For later PC review, open `Scenes/UI/CampaignFXPreview.tscn` as a standalone scene. It is a visual-only arrangement of the four effects, not an actual campaign map. After reviewing, integrate the effects with the real campaign controls, ensure text and lock states are visible, and adjust intensity for the chosen artwork and screen size.

The script and preview have only been statically parsed; Godot, visual playback, input and performance have not been tested. The previously generated map, icons and art brief remain concept assets, not imported gameplay assets.
