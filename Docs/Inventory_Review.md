# Inventory review checklist

Implementation is on the active branch, not merged. Godot has not been run. Back up saves and use a disposable profile for the first run.

## Presentation

- Check inventory at normal and narrow landscape resolutions: scroll both the category strip and item grid, select items, close with mouse/touch/Escape, and confirm the world does not pan or place anything behind the modal.
- Verify rarity frames and glints are legible over the portrait background, no magenta edge fringe remains, and the mutant portrait itself remains stationary. The larva gently floats; particles and edge glints animate independently. Check that gene icons equal the catalog's gene count and remain identifiable.
- Check the DNA menu from both roster and breeder. Confirm available quantities, disabled controls for 100%/busy mutants, revalidation after item use, and closing/back behavior.

## Persistence and map

- Store and replace a leveled mine with gold in its storage, an empty habitat, and a decoration/path; verify levels, stored resources, habitat identity and grid footprint after restarting. Two identical buildings at different levels must remain separate.
- Never store Town Hall, breeder, larva machine, occupied habitat or a building being upgraded. Storing a builder hut requires an idle builder and reduces the count by one; placing it restores that builder. Test both operations and save failures. For mouse use, disabled Store buttons provide the reason as a tooltip.
- Cancel placement or choose an invalid cell: the item must remain in inventory, with no ghost saved. Test full save-write failure and primary-only failure; confirm either the original map building or the stored item is retained and both copies never disappear.
- Check purchase caps across placed + stored buildings, including all habitat genes in the same pool. Returning a stored building must not charge gold or grant placement quests/builder rewards again. Test v1 and v2 maps separately; changing map layouts currently prevents placing a previously stored record rather than converting it.
- Check legacy `building:` items, non-DNA item use, larva machine full/missing/valid cases, and all category filters. Breed DNA items in inventory have no Use action.

Static GDScript parsing and an offline transaction model do not test the engine, rendering, signals, or filesystem failure handling.
