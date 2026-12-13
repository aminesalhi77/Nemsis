# Tideglass Ranger — experimental pilot, not approved

The concept is an original Aqua harpooner. This is an isolated test, not a roster or shop release.

## How to test on PC

Open `Scenes/Dev/TideglassRangerStudio.tscn` in Godot and run the current scene (F6). Idle plays on load. Use **AQUA / TIDEHOOK THRUST**, **HURT**, **PERSONALITY** (flex), **IDLE**, and **DEFEAT** to review the clips. Pause, scrub the timeline, change speed, toggle VFX or face left with the controls. The target is for rehearsal only.

Alternatively, `Scenes/Dev/TideglassRangerCombat.tscn` attempts an actual CombatScene in replay mode with a temporary in-memory catalog entry. Neither scene has been run in Godot; replay save isolation and every runtime path require confirmation on PC. Use a disposable save for testing.

## Motion and source honesty

`Scripts/Tools/build_tideglass_pilot.py` generates the rig and four separate JSON clips. Each contains 115 distinct sample times, produced from individually designed procedural curves and gesture phases, **not 115 individually hand-authored poses**. Holds mean some sampled poses intentionally repeat. This is a prototype for evaluating the proposal, not proof that a dense key count creates quality.

- Idle: roughly 7.6 seconds at 30 timeline frames/s; weight sway, body and head movement, independent secondary motion. Blinking uses the existing independent eyelid effect, not keyed eye art.
- Flex: 3.8 seconds; looks back, shifts a free arm and harpoon, and moves its tail. These are intended beats; visual readability is unverified.
- Aqua attack: 3.8 seconds. Wind-up 0–25, strike 25–45, contact 45–55, recovery 55–114; release 33, contact 45. Existing director owns movement/contact, and scoped water-pressure VFX are presentation-only.
- Hurt: 3.8 seconds; procedural flinch, stagger, recovery. Needs timing review.
- Defeat: inherited shared ash clip and effect; no new defeat timeline.

## Review limitations

The body parts were generated separately and assembled from provisional overlapping shapes. The free arm, shoulder sockets, lower legs, tail and spear grip may show visual disconnects or art mismatch as they move. The static neutral composite is not evidence of motion quality. The magenta extraction uses a heuristic; inspect for fringe and transparency defects. The same leg artwork is currently used for both legs. It is not yet a production-quality rig.

No reference game asset, animation or code is incorporated. The previous Big Bo$$ sampled reference frames informed the general need for layered motion and independent changes, not this character's specific acting. No Godot, shader compilation, runtime combat, sound, save, export, visual or performance test has been performed. Existing mutants remain unchanged in design; shared rig/visual registry and VFX composer have pilot-specific additions.
