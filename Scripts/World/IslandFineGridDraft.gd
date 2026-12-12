extends RefCounted
## Pure, opt-in draft only: never loads a building or reads/writes saves.
## refine_layout supplies the fresh-game v2 grid; prepare remains a dry run.
## No existing save is converted by this script.
const Adapter = preload("res://Scripts/World/IslandWorldAdapter.gd")
const Proposal = preload("res://Scripts/World/IslandSaveProposal.gd")
const FACTOR := 2

static func refine_layout(old_islands: Array) -> Array:
	var old_adapter = Adapter.new()
	if not old_adapter.configure(old_islands):
		return []
	var refined: Array = old_islands.duplicate(true)
	for island: Dictionary in refined:
		island["axis_x"] = island["axis_x"] / float(FACTOR)
		island["axis_y"] = island["axis_y"] / float(FACTOR)
		island["size"] = island["size"] * FACTOR
		if island.has("allowed_cells"):
			var fine_cells: Dictionary = {}
			for cell: Vector2i in island["allowed_cells"]:
				for dx in range(FACTOR):
					for dy in range(FACTOR):
						fine_cells[cell * FACTOR + Vector2i(dx, dy)] = true
			island["allowed_cells"] = fine_cells
	# Namespaces must still be disjoint after subdivision.
	var new_adapter = Adapter.new()
	if not new_adapter.configure(refined):
		return []
	return refined

static func prepare(records: Array, old_islands: Array) -> Dictionary:
	var refined := refine_layout(old_islands)
	if refined.is_empty():
		return {"ok": false, "reason": "invalid_layout", "records": []}
	var old_adapter = Adapter.new()
	var new_adapter = Adapter.new()
	if not old_adapter.configure(old_islands) or not new_adapter.configure(refined):
		return {"ok": false, "reason": "invalid_layout", "records": []}
	var result: Array = []
	var occupied: Dictionary = {}
	for item: Variant in records:
		if not item is Dictionary:
			return {"ok": false, "reason": "invalid_record", "records": []}
		for key: String in ["grid_x", "grid_y", "size_x", "size_y"]:
			if not item.has(key) or not Proposal._whole_number(item[key]):
				return {"ok": false, "reason": "invalid_footprint", "records": []}
		if item.has("fine_footprint_factor"):
			return {"ok": false, "reason": "already_converted", "records": []}
		var old_origin := Vector2i(int(item["grid_x"]), int(item["grid_y"]))
		var old_size := Vector2i(int(item["size_x"]), int(item["size_y"]))
		var hit: Dictionary = old_adapter.global_to_local(old_origin)
		if hit.is_empty() or not old_adapter.footprint_fits(old_origin, old_size):
			return {"ok": false, "reason": "outside_island", "records": []}
		if item.has("island_id") and str(item["island_id"]) != str(hit["island_id"]):
			return {"ok": false, "reason": "island_id_mismatch", "records": []}
		var new_hit: Dictionary = new_adapter.local_to_global(hit["island_id"], hit["cell"] * FACTOR)
		if new_hit.is_empty():
			return {"ok": false, "reason": "outside_island", "records": []}
		var new_origin: Vector2i = new_hit["cell"]
		var new_size: Vector2i = old_size * FACTOR
		if not new_adapter.footprint_fits(new_origin, new_size):
			return {"ok": false, "reason": "outside_island", "records": []}
		for x in range(new_origin.x, new_origin.x + new_size.x):
			for y in range(new_origin.y, new_origin.y + new_size.y):
				var cell := Vector2i(x, y)
				if occupied.has(cell):
					return {"ok": false, "reason": "overlapping_footprints", "records": []}
				occupied[cell] = true
		var copy: Dictionary = item.duplicate(true)
		copy["grid_x"] = new_origin.x
		copy["grid_y"] = new_origin.y
		copy["size_x"] = new_size.x
		copy["size_y"] = new_size.y
		copy["fine_footprint_factor"] = FACTOR
		result.append(copy)
	return {"ok": true, "reason": "", "records": result, "islands": refined}
