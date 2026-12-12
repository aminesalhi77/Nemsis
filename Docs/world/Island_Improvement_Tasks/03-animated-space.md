# 03 — Animated space and stars

**Status:** not started. **Depends on:** map and grid review. **Review gate:** user watches the scene before step 04.

## Reasoning and objective

The current `FloatingSpaceBackdrop.gd` already moves an overscanned space plate and instantiates procedural stars; the user reports that the background did not look animated. Verify the actual layer ordering, visibility, bounds, timing and scale before changing it. Improve perceptibility, not just the presence of animation code. The islands and portal must stay visually in front.

## Tasks

- [ ] Trace the live scene integration, process modes, relative/absolute z-order, plate overscan, camera bounds, animated offsets and star field. Identify plausible causes for motion being invisible; distinguish code observations from in-engine findings.
- [ ] Create a layered space view with discernible smooth, continuous parallax, blinking code-generated stars and restrained movement; preserve readable buildings and the existing portal effect. Avoid obvious looping seams, blank edges or camera-revealed gaps, including common PC and mobile aspect ratios and zoom limits.
- [ ] Keep the animation visual-only: no collision, save data, placement or input changes. Bound redraw frequency, draw calls, texture memory and particle count for mobile; consider reduced-motion/performance controls if justified.
- [ ] Add/update static/model checks for layer integration and coverage through motion extremes, process logic, star bounds, wrapping and independence from gameplay. Verify existing backdrop and integration guards. Do not use the engine or screenshots.

## Acceptance and review

The user confirms background movement and star twinkling are plainly visible without distracting gameplay, checks exposed edges while panning/zooming and reports performance on PC/mobile when available. Static checks cannot establish visual appearance or frame rate.
