# Space Gold Vault — phased work

Concept mapping: levels 1–8 use their corresponding GoldVault_Space_Level_01–08 concepts. Level 9 uses the original GoldVault_Space_Level_10 concept; level 10 uses GoldVault_Space_Level_09_Reworked. All ten levels are now wired. The preparation scripts require the concept and empty-reference images from the local Concepts directory; those source images are not bundled, while the prepared runtime assets are committed.

Phases 1–10 replace levels 1–10. The maximum is level 10. Levels 1–3 occupy 2×2 cells; level 4 grows to 3×3 and levels 5–7 remain 3×3, and level 8 grows to 4×4 and levels 9–10 remain 4×4 using the existing space checks. Capacity remains 4,000 times level and costs use the existing upgrade rules. The building shop lists only level 1 Gold Vault using its full-art card and the existing 300 gold purchase price. Additional level 1 vaults are available up to the existing Town Hall vault limit; upgrades happen on the map. Gold is a shared pool, not individually stored in vaults: each finished vault will show the same `current_gold / max_gold_capacity` fraction. Levels 1–4 and 6 use inpainted empty bases; levels 5 and 7–10 use separately generated empty-glass edits. They progressively reveal portions of the original window artwork at empty, low, medium, high and full thresholds. Full means at least 100% of capacity, at which point every level displays its complete original full artwork before visual light effects. Each cyan lamp dims and brightens slowly; level 2 has three coin windows and a stationary roof vent. Level 3 has two windows and two lamps with independent slow pulses. Level 10 stocks its front and tower windows in groups, with pulsing tower panels and a front lamp; its door and walkways remain fixed. Level 9 stocks window groups, pulses its beacon and status lights, and restores the original artwork at full capacity. Level 8 stocks selected dome shelf groups as the balance rises, restores full art at capacity, and pulses its strip and lamps; the color-extracted coin overlays and alignment are approximate. Level 7 has two barred storage cylinders, approximate coin-top overlays at partial fill, staggered lights and a keypad highlight. Level 6 has three portholes, a gently pulsing lamp, console pixels and a rim glint; the door remains fixed. Level 5 has two large glass bays and staggered cyan light panels; the gears remain fixed. Level 4 includes the round and barred coin windows, pulsing lights and keypad highlights; its roof equipment and door remain static. The display is visual only and does not alter gold. Footprint and level are saved by the existing building system. Ghosts hide effects.

The magenta matte and inpainted panes are approximate; partial rectangular reveals may show seams, and blinking alignment, mirrored rotation, scaling, placement and actual appearance require the user's Godot review. Godot was not run.

## Activity pass — level 1

Level 1 adds a soft periodic rim glint, a slow lamp with two brief dimming blinks, and intermittent coin reflections only while the shared gold balance is positive. The door, lamp cage and coin artwork remain fixed. Existing fill stages, shared capacity and ghost behavior are unchanged. The highlight path and window reflections are approximate overlays and require in-game inspection, including mirrored placement and every fill state.

## Activity pass — level 2

Level 2 adds a slowly breathing lamp with brief double-blinks, a restrained moving reflection on the roof vent louvers, a periodic door-rim glint, and three staggered coin reflections only when shared gold is positive. The vent housing, door and coin artwork remain fixed; fill stages and ghost behavior are unchanged. The vent path, rim path, reflections and their alignment in flipped views require in-game review.

## Activity pass — level 3

The two caged lamps breathe in opposite phases and briefly dim at different times. A periodic glint crosses the existing door rim, and two staggered coin reflections appear only while the shared balance is positive. The door, reinforced corners and coin art remain fixed; fill and ghost behavior are unchanged. Verify both lamp masks, rim path, reflections and mirrored placement in Godot.

## Activity pass — level 4

A caged lamp breathes and double-blinks, the three roof indicators dim in sequence, two keypad LEDs flicker independently, and a highlight sweeps across the fixed door rim. The round window glints only when shared gold is positive; the barred rear window is left undisturbed. Fill logic, geometry and ghost behavior are unchanged. All overlays, especially the rim path, keypad alignment and mirrored view, require Godot visual review.

## Activity pass — level 5

The three existing cyan edge panels dim sequentially, a restrained scan passes over the roof slats, a glint crosses the fixed door rim, and two separate reflections appear on the coin bays only while shared gold is positive. The original door gears remain baked and motionless; fill and ghost behavior are unchanged. Check roof-slat paths, rim, windows, magenta fringe, and flipped alignment in Godot.

## Activity pass — level 6

The caged lamp breathes and briefly double-blinks; both consoles pulse independently, a passing highlight follows sampled points on the fixed upper cyan security strip, and three coin-window glints appear only when shared gold is positive. The door and ring do not rotate. Coin fill, footprint and ghost behavior are unchanged. The path, console marks, coin glints and flipped alignment require Godot visual testing.

## Activity pass — level 7

The three lamps dim in sequence, two keypad indicators pulse independently, a highlight follows the fixed door rim, and two staggered coin glints appear only at positive shared balance. The right cylinder reveal extends lower to include the bottom of its stacks; at full capacity the complete original artwork is shown. Intermediate cropped fills and their approximate drawn stack tops remain a visual approximation. Check bars, glints, crop transitions, rim and mirrored placement in Godot.

## Activity pass — level 8

The center cyan strip breathes and carries a passing security highlight, while the two caged lamps pulse independently with occasional brief dimming. Staggered reflections appear on the central treasury shelf and front porthole only when shared gold is positive. Dome ribs, shelves and door remain fixed; fill groups and ghost behavior are unchanged. Check coin overlay alignment, strip path, lamp masks and mirrored placement in Godot.

## Activity pass — level 9

The beacon breathes and double-blinks, rooftop indicators dim in sequence, and a passing highlight follows sampled points on the fixed security ring. The left coin window glints at positive balances; the larger front bay glints only when its medium-or-higher fill stage is visible. The door, ring and antenna structure remain fixed. Coin extraction and all activity paths require Godot visual review, including mirrored placement.

## Activity pass — level 10

Tower panels dim in sequence, the front lamp breathes and double-blinks, a console indicator pulses, and a reflection travels within the central glass walkway panel. The front coin bay glints at positive balances; the central tower window glints only when its medium-or-higher fill stage is visible. The door, antennas, walkway frames and towers remain fixed. Check all masks, reflections, approximate coin extraction and mirrored placement in Godot.

**Shop cap update:** Vault construction now uses provisional Town Hall level 1–10 caps of 1 / 1 / 2 / 2 / 2 / 3 / 3 / 3 / 4 / 4. Existing vaults are not removed if over the current cap. Runtime verification is pending.
