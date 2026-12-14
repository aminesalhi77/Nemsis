# Arena I visual design

## Hierarchy and composition

- **Orientation:** a restrained title, clear back action, campaign notice and progress bar sit above the main content. Progress is derived from the actual saved campaign value; an invalid value is reported instead of displayed as real progress.
- **Journey:** the left side is the volcanic map with a serpentine route, separate numbered level nodes and a distinct boss medallion every fifth level. Locked nodes are dimmed, completed nodes are marked and the selected node has its own ring effect. Ten nodes are paginated to keep targets legible.
- **Decision:** the detail panel uses the existing Nemsis navy/gold UI skin, lists the selected state, recommended level and boss passive, and displays each wave as separate mutant portrait cards. First-clear and repeat rewards are separate, with icons where suitable. Fight is enabled only when the campaign is configured and the level is unlocked. Selecting a level never changes a save.
- **Responsive layout:** wide viewports use side-by-side map and details; narrow viewports stack them. Content scrolls in the detail panel. Sizes are based on containers and viewport dimensions, not project-wide UI scaling.

## Effects and performance boundaries

The map layers original background art, subtle canvas-shader edge haze, a small third-party MIT ash particle layer, a route, nodes and foreground UI. The moving ambient motes and node-ring spark positions can be calculated by the optional C/C++ GDExtension; all drawing and UI remain in Godot. If the extension is missing or older, the corresponding GDScript calculation remains available. This isolates a presentation optimization from game rules and avoids requiring a native binary on every device. The art assets remain separate from animated light, so motion can be adjusted independently.

There is no measured performance gain yet: a native call and packed-array creation can outweigh the arithmetic savings for small counts. Profile both paths on the actual target hardware before increasing particles or moving more work to native code. The shader is a full-map pass and should also be assessed on low-end/mobile devices. The existing reduced-motion flag on the effects control does not yet provide a complete global accessibility setting for ash and all transitions.

## Review still required

No Godot run has been performed in this environment. On a disposable save, review node readability, portrait crops and transparency, scrolling, touch hit areas, locked/completed states, button focus and both narrow and wide layouts. Compare the two native/fallback effects visually and profile them. Verify the new shader and third-party particle scene render on the intended renderer. Art and appearance have not been visually approved by the user.
