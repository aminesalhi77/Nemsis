extends RefCounted
## Positive-edge v2 expansion only. Keeps every existing fine-grid coordinate.
## Color-derived terrain candidates; not proof of visual/placement safety.
const Adapter = preload("res://Scripts/World/IslandWorldAdapter.gd")
const Cells = preload("res://Scripts/World/IslandFineGridExtraCells.gd")
const EXPECTED: Dictionary = {"upper_left": Vector2i(16, 16), "front": Vector2i(18, 18), "right": Vector2i(14, 14)}

static func extend(refined_islands: Array) -> Array:
	var old_adapter = Adapter.new()
	if not old_adapter.configure(refined_islands) or refined_islands.size() != EXPECTED.size():
		return []
	var result: Array = refined_islands.duplicate(true)
	for island: Dictionary in result:
		var id: String = island["id"]
		if not EXPECTED.has(id) or island["size"] != EXPECTED[id] or not Cells.EXTRA.has(id):
			return []
		var old_size: Vector2i = island["size"]
		var allowed: Dictionary = {}
		for x in range(old_size.x):
			for y in range(old_size.y):
				var cell := Vector2i(x, y)
				if not island.has("allowed_cells") or island["allowed_cells"].has(cell):
					allowed[cell] = true
		for cell: Variant in Cells.EXTRA[id]:
			if not cell is Vector2i or cell.x < 0 or cell.y < 0 or cell.x >= old_size.x + 2 or cell.y >= old_size.y + 2:
				return []
			if cell.x < old_size.x and cell.y < old_size.y:
				return []
			allowed[cell] = true
		island["size"] = old_size + Vector2i(2, 2)
		island["allowed_cells"] = allowed
	var new_adapter = Adapter.new()
	if not new_adapter.configure(result):
		return []
	return result
