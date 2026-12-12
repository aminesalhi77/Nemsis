# 03 — Animated space and stars

**Status:** provisional implementation; awaiting PC visual review. **Depends on:** map and grid review. **Review gate:** user watches the scene before step 04.

## Reasoning and objective

The current `FloatingSpaceBackdrop.gd` already moves an overscanned space plate and instantiates procedural stars; the user reports that the background did not look animated. Verify the actual layer ordering, visibility, bounds, timing and scale before changing it. Improve perceptibility, not just the presence of animation code. The islands and portal must stay visually in front.

## Tasks

- [ ] Trace the live scene integration, process modes, relative/absolute z-order, plate overscan, camera bounds, animated offsets and star field. Identify plausible causes for motion being invisible; distinguish code observations from in-engine findings.
- [ ] Create a layered space view with discernible smooth, continuous parallax, blinking code-generated stars and restrained movement; preserve readable buildings and the existing portal effect. Avoid obvious looping seams, blank edges or camera-revealed gaps, including common PC and mobile aspect ratios and zoom limits.
- [ ] Keep the animation visual-only: no collision, save data, placement or input changes. Bound redraw frequency, draw calls, texture memory and particle count for mobile; consider reduced-motion/performance controls if justified.
- [ ] Add/update static/model checks for layer integration and coverage through motion extremes, process logic, star bounds, wrapping and independence from gameplay. Verify existing backdrop and integration guards. Do not use the engine or screenshots.

## Acceptance and review

The user confirms background movement and star twinkling are plainly visible without distracting gameplay, checks exposed edges while panning/zooming and reports performance on PC/mobile when available. Static checks cannot establish visual appearance or frame rate.

## Work in progress — awaiting user visual review

Code inspection showed the old live backdrop already moved: its parent is at z −55, the plate/stars/ship are relative children, and the island art is at z −50. The existing plate drifted slowly within 30% overscan and the procedural star field redrew at 24 fps; those facts do not establish why the user did not see motion in Godot.

The space plate still drifts, and a faint second independently drifting nebula layer reuses the same texture. A second field adds 60 procedural stars drifting at 2.2× the ordinary rate; both star fields stay behind islands and are redrawn at a bounded 24 fps. The additional texture node shares the existing image rather than loading another asset. The first plate's 15% edge overscan exceeds its 10% excursion; the new plate's 25% exceeds its 16% excursion. The backdrop also extends beyond the map art bounds. These bounds and the expected z ordering were checked statically, not visually. The new layer increases drawing work; mobile performance is unmeasured.

Backdrop, star, island integration and defringing static/numerical guards passed, and both visual scripts plus the updated manual test passed `gdparse`. Godot was not run. User must check visible movement, star twinkle, brightness, edges and performance on PC/mobile, as well as the still-pending reviews of steps 01–02.
