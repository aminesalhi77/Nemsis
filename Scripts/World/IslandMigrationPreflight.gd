extends RefCounted
## Read-only validation of legacy records before presenting a migration.
## Instantiated scenes never enter the tree and never register as buildings.
const Proposal = preload("res://Scripts/World/IslandSaveProposal.gd")

static func inspect(records: Array, islands: Array) -> Dictionary:
	var proposal: Dictionary = Proposal.propose(records, islands)
	if not proposal.get("complete", false):
		# No-space proposals still need resource and overlap checks, otherwise a
		# corrupt legacy record could be mistaken for an ordinary capacity issue.
		for issue: Dictionary in proposal.get("issues", []):
			if issue.get("reason", "") != "no_space_found":
				return proposal
	var seen: Dictionary = {}
	var issues: Array[Dictionary] = []
	for i in range(records.size()):
		var record: Dictionary = records[i]
		var path: String = str(record.get("scene_path", ""))
		if path.is_empty() or not ResourceLoader.exists(path):
			path = "res://Scenes/Buildings/%s.tscn" % str(record.get("building_name", ""))
		if not ResourceLoader.exists(path):
			issues.append({"record_index": i, "reason": "missing_building_scene"})
			continue
		var scene: PackedScene = load(path) as PackedScene
		var sample: Variant = scene.instantiate() if scene else null
		if not sample is Building:
			if sample:
				sample.free()
			issues.append({"record_index": i, "reason": "invalid_building_scene"})
			continue
		var level: Variant = record.get("current_level", 1)
		if not Proposal._whole_number(level) or int(level) < 1 or int(level) > sample.max_level:
			issues.append({"record_index": i, "reason": "invalid_building_level"})
		sample.free()
		var origin := Vector2i(int(record["grid_x"]), int(record["grid_y"]))
		var size := Vector2i(int(record["size_x"]), int(record["size_y"]))
		var overlap: bool = false
		for x in range(origin.x, origin.x + size.x):
			for y in range(origin.y, origin.y + size.y):
				var cell := Vector2i(x, y)
				if seen.has(cell):
					overlap = true
				seen[cell] = true
		if overlap:
			issues.append({"record_index": i, "reason": "legacy_footprint_overlap"})
	if not issues.is_empty():
		return {"complete": false, "proposals": [], "issues": issues}
	return proposal

## Validate a saved island layout before instantiating anything. Fails closed
## rather than letting restore skip a missing building or overwrite a cell.
static func inspect_island_save(records: Array, islands: Array, layout_id: String = "floating_islands_v1") -> Dictionary:
	var adapter = preload("res://Scripts/World/IslandWorldAdapter.gd").new()
	if not adapter.configure(islands):
		return {"ok": false, "reason": "invalid_layout"}
	var occupied: Dictionary = {}
	for entry: Variant in records:
		if not entry is Dictionary:
			return {"ok": false, "reason": "invalid_record"}
		for key in ["grid_x", "grid_y", "size_x", "size_y"]:
			if not entry.has(key) or not Proposal._whole_number(entry[key]):
				return {"ok": false, "reason": "invalid_footprint"}
		var origin := Vector2i(int(entry["grid_x"]), int(entry["grid_y"]))
		var size := Vector2i(int(entry["size_x"]), int(entry["size_y"]))
		if entry.has("fine_footprint_factor"):
			var factor: Variant = entry["fine_footprint_factor"]
			if layout_id != "floating_islands_v2" or not Proposal._whole_number(factor) or int(factor) != 2 or size.x % 2 != 0 or size.y % 2 != 0:
				return {"ok": false, "reason": "invalid_fine_footprint_factor"}
		if not adapter.footprint_fits(origin, size):
			return {"ok": false, "reason": "outside_island"}
		var path: String = str(entry.get("scene_path", ""))
		if path.is_empty() or not ResourceLoader.exists(path):
			path = "res://Scenes/Buildings/%s.tscn" % str(entry.get("building_name", ""))
		if not ResourceLoader.exists(path):
			return {"ok": false, "reason": "missing_scene"}
		var packed: PackedScene = load(path) as PackedScene
		var sample: Variant = packed.instantiate() if packed else null
		if not sample is Building:
			if sample:
				sample.free()
			return {"ok": false, "reason": "invalid_scene"}
		var level: Variant = entry.get("current_level", 1)
		var valid_level: bool = Proposal._whole_number(level) and int(level) >= 1 and int(level) <= sample.max_level
		sample.free()
		if not valid_level:
			return {"ok": false, "reason": "invalid_level"}
		for x in range(origin.x, origin.x + size.x):
			for y in range(origin.y, origin.y + size.y):
				var cell := Vector2i(x, y)
				if occupied.has(cell):
					return {"ok": false, "reason": "overlapping_footprints"}
				occupied[cell] = true
	return {"ok": true, "reason": ""}
