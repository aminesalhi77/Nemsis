# Space Gold Mine — phase 1

Level 1 uses the approved generated mine, prepared from the local magenta-backed concept using `Scripts/tools/prepare_gold_mine_level1.py`. The magenta matte is approximate and must be reviewed at edges and through enclosed openings. The original art and local concepts remain untouched.

The level 1 activity node uses original-image coordinates, skips placement ghosts, follows sprite flipping/offset and leaves economy and footprints unchanged. Its lamp dims, small ore pieces travel down the chute, light dust drifts near the machinery, and bright marks move across the exposed gear rim. The partially obscured gear and drill body remain baked into the image: this is an approximate motion illusion, not a true separated rotating drill. There is no visible conveyor in level 1. Other levels currently retain their original art and will be handled in later phases.

Godot runtime, placement, sprite fit, matte edges, ghost behavior and visual quality have not been tested. Gold coin artwork and the requested production rebalance are not implemented in this phase.

## Phase 2

Level 2 now uses its approved artwork, with five separately timed cyan indicators, exhaust from the actual chimney, occasional drilling dust and travelling gold details on the conveyor. Gold nuggets already baked into the original conveyor remain stationary; the movement overlays are an approximation rather than a fully separated belt. The exposed drill screw is split into `Effects/Level02_Drill.png` and rocks/vibrates gently, including a stationary piece on placement ghosts. This is 2D rocking, not true axial rotation. Its concealed backing is inpainted and can be blurred; the split edge, antialiasing, drill depth, ghost/flip placement and alpha matte all need visual review in Godot. Economy and footprint rules are unchanged.

## Phase 3

Level 3 uses its approved artwork, two separately timed cyan roof beacons, additional gold moving along the existing conveyor and light dust at the drill's ground contact. The visible screw is detached into `Effects/Level03_Drill.png`, with gentle 2D rocking and vibration; its stationary housing remains in the base, and ghosts draw the detached screw in its resting position. This is not true axial rotation. Baked conveyor nuggets remain in place, and the screw's inpainted backing is approximate and blurred. Runtime layering, sprite fit, the separate-screw pivot, matte edges and visual quality need Godot review. Economy and footprint rules remain unchanged.

## Phase 4

Level 4 uses its approved artwork, four staggered cyan work lights, extra moving ore on the chute, two roof exhausts and light drilling dust. The lower cutting head is separated into `Effects/Level04_Cutter.png` and rocks/vibrates subtly, including a static resting position for ghosts; the supporting arms remain fixed. This is not true rotary motion. The hidden backing is inpainted and notably blurred, and original chute ore remains baked in place. Review head alignment and attachment, repair edges, layering, flipped/ghost placement and alpha matte in Godot. The 3×3 footprint and economy remain unchanged.

## Phase 5

Level 5 uses its approved artwork. Independently pulsing chamber lights and travelling highlights on the front of the extraction ring suggest active refining; the metal ring itself remains baked and does not rotate. Extra gold pieces travel over the existing conveyor, whose original nuggets remain stationary, and light dust appears by the drill. The exposed drill tip is separated into `Effects/Level05_Drill.png` and gently rocks/vibrates, including a stationary version on ghosts; it is not true axial rotation. The background behind it is approximately inpainted and blurred. Check drill attachment, inpaint seam, ring-light alignment, belt layering, ghost/flip and alpha edges in Godot. Footprint and economy are unchanged.

## Phase 6

Level 6 uses its approved smelter art, two independently moving exposed drill tips, a soft molten-chamber pulse, independently dimming control screens and smoke over the two roof stacks. Pink smoke painted against the magenta concept background was removed approximately, rather than compositing that fake background into the game. The tips are stored as `Effects/Level06_DrillLeft.png` and `Effects/Level06_DrillRight.png`, and draw at rest on ghosts. Their small reciprocating motion is not axial rotation. Behind them the reconstruction is blurred with potential residual outlines; matte fringe and some dark-magenta embedded gaps can remain. The impact of removal on smoke, gaps, casing and edges, as well as drill attachment, ghost/flip placement and layering, require in-game review. No conveyor was invented; footprint and economy remain unchanged.

## Phase 7

Level 7 uses its approved tower artwork. Small gold pieces travel down the conveyor, highlights move along two transparent gold pipes, four lights dim independently, and glints travel along the visible gear. The conveyor's original large gold pieces and gear remain baked into the artwork; the gear is not truly rotating. An attempt to separate the original nuggets caused an unacceptable smeared reconstruction, so the original belt was retained rather than shipping that repair. The magenta matte, belt overlays, gear and pipe-highlight alignment, ghost/flip and visual quality require in-game review. No footprint or economy rules changed.

## Phase 8

Level 8 uses its approved furnace art, a subtle animated molten-pool highlight, four independently dimmed lights, light exhaust from actual vents, and small added gold pieces on the feed conveyor. The ore is faded behind the foreground drive housing; the larger original pieces remain baked in place. The isolated lower cutter is separated against transparent sky into `Effects/Level08_Cutter.png`; the fixed upper housing remains attached and the head vibrates by less than a source pixel rather than rotating. Ghosts draw the cutter at rest. A limited magenta-speck cleanup was applied near the separated head; the rest of the matte and its seam still require visual review. Godot rendering, apparent movement, attachment, belt occlusion and flipped/ghost behavior were not tested. The 4×4 footprint and economy remain unchanged.

## Phase 9

Level 9 uses its approved magnetic-arch art. Its isolated lower cutter gently vibrates and is shown at rest on ghosts; its backing is transparent rather than inpainted. Furnace glow, six independently dimming lights, local magnetic-coil pulses and light vent exhaust add activity. Small ore pieces move only on the visible lower belt before the foreground housing and arch; the source's original nuggets remain fixed. Translucent energy marks are baked into the supplied art and remain stationary; they cannot be removed cleanly without reconstructing the arch and glass. Check that these do not read as a duplicate effect, and review the cutter seam, pink/magenta matte fringes, belt layering and flipped/ghost behavior in Godot. Footprint and economy remain unchanged.

## Phase 10

Level 10 uses its approved expanded refinery artwork, with a vibrating lower cutter split over transparent sky, a softly pulsing molten furnace, four separately dimmed lights and light exhaust from the actual vents. The foreground furnace belt includes ore that fades behind its drive housing; added pieces also travel along the left input belt and small added ingots travel along the visible output belt toward storage. Original nuggets and ingots remain baked in place. The cutter does not truly rotate, and draws at rest on ghosts. Review attachment, alpha cleanup, belt layering, screen-space size and ghost/flip behavior in Godot. The 4×4 footprint and economy remain unchanged.

## Gold currency icon

The selected N coin concept was keyed from magenta into `Assets/UI/Currency/Gold_N_Coin.png`. The HUD and main-menu mini-counter use that icon; copies of the shop counter and gold action button artwork carry the same coin because the originals had coin art baked in. The original ShopKit and theme files remain unchanged, including gem assets. The shop now uses the redesigned level-one Gold Mine artwork rather than its old pre-rendered card image. The coin is a visual change only: balances, prices, collection, saves and production are unchanged in this phase. Readability at 16 pixels, matte fringes, counter/button alignment, label fit and runtime rendering require review in Godot.

## Provisional gold production

Gold Mine base income is selected by level in `Scripts/World/GoldMineBuilding.gd`. Levels 1–10 generate **25, 40, 60, 85, 115, 150, 190, 235, 285, 340 gold per economy tick**, respectively. The default tick is five seconds; existing style/achievement multipliers apply, and mine storage and vault-capacity rules still limit production and collection. The building information panel continues to display the multiplier-adjusted per-tick value through `get_income_per_tick()`.

This replaces the old doubling curve **for Gold Mines only**, including existing saves: their serialized `income` is no longer authoritative, so a level 10 mine saved with 12,800 per tick will now use 340 before multipliers. Existing `stored_gold`, `max_storage`, upgrade cost, footprint and timers remain loaded as before. Saving records the new level-derived income for compatibility. Other building incomes and upgrade growth are unchanged. Balance is provisional; `Scripts/tests/test_gold_mine_production.gd` is a manual Godot test that has not been run, and real upgrade, save/load, multiplier and economy testing remains necessary.
