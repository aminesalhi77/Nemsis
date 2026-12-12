extends RefCounted
## Dry-run only: never reads or writes saves, instantiates nodes or moves a
## building. Output needs explicit player review and a future migration layer.
const Grids = preload("res://Scripts/World/SeparateIslandGrids.gd")

static func _whole_number(value: Variant) -> bool:
	if value is int:
		return abs(value) <= 100000
	if value is float:
		return is_finite(value) and absf(value) <= 100000.0 and value == floor(value)
	return false

## Returns an all-or-nothing set of proposed destinations or a list of issues.
## The input records are never changed. `record_index` refers to the original
## array; no output is safe to apply if records/layout change before approval.
## First-fit is conservative: failure does not prove no other packing exists.
static func propose(records: Array, islands: Array) -> Dictionary:
	var issues: Array[Dictionary] = []
	if not Grids.layout_valid(islands):
		return {"complete": false, "proposals": [], "issues": [{"reason": "invalid_layout"}]}
	var work: Array[Dictionary] = []
	for i in range(records.size()):
		var record: Variant = records[i]
		if not record is Dictionary:
			issues.append({"record_index": i, "reason": "invalid_record"})
			continue
		var numeric: bool = true
		for key in ["grid_x", "grid_y", "size_x", "size_y"]:
			if not record.has(key) or not _whole_number(record[key]):
				numeric = false
				break
		if not numeric or int(record.get("size_x", 0)) <= 0 or int(record.get("size_y", 0)) <= 0:
			issues.append({"record_index": i, "reason": "missing_or_invalid_footprint"})
			continue
		var scene_path: Variant = record.get("scene_path", "")
		var building_name: Variant = record.get("building_name", "")
		if not ((scene_path is String and not scene_path.is_empty()) or (building_name is String and not building_name.is_empty())):
			issues.append({"record_index": i, "reason": "missing_building_identity"})
			continue
		var size := Vector2i(int(record["size_x"]), int(record["size_y"]))
		work.append({"index": i, "size": size, "area": size.x * size.y})
	if not issues.is_empty():
		return {"complete": false, "proposals": [], "issues": issues}
	# Larger footprints first; stable index tie-break makes the result repeatable.
	work.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["area"] == b["area"]:
			return a["index"] < b["index"]
		return a["area"] > b["area"]
	)
	var occupied: Dictionary = {}
	var proposals: Array[Dictionary] = []
	for item: Dictionary in work:
		var size: Vector2i = item["size"]
		var found: bool = false
		for island: Dictionary in islands:
			var island_id: String = island["id"]
			var bounds: Vector2i = island["size"]
			for y in range(maxi(0, bounds.y - size.y + 1)):
				for x in range(maxi(0, bounds.x - size.x + 1)):
					var cell := Vector2i(x, y)
					if not Grids.can_place(island_id, cell, size, islands, occupied):
						continue
					if not occupied.has(island_id):
						occupied[island_id] = {}
					for fx in range(x, x + size.x):
						for fy in range(y, y + size.y):
							occupied[island_id][Vector2i(fx, fy)] = true
					proposals.append({"record_index": item["index"], "island_id": island_id, "cell": cell, "size": size})
					found = true
					break
				if found:
					break
			if found:
				break
		if not found:
			issues.append({"record_index": item["index"], "reason": "no_space_found"})
	if not issues.is_empty():
		return {"complete": false, "proposals": [], "issues": issues}
	proposals.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["record_index"] < b["record_index"])
	return {"complete": true, "proposals": proposals, "issues": []}
