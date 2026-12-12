extends RefCounted
## Pure placement / save-audit helpers for the future island map.
## Regions are provisional grid-space Rect2i values, not world-space art bounds.
## This script does not alter the active map, saves, or records.

static func regions_valid(regions: Array[Rect2i]) -> bool:
	if regions.is_empty():
		return false
	for i in range(regions.size()):
		var region: Rect2i = regions[i]
		if region.size.x <= 0 or region.size.y <= 0:
			return false
		for j in range(i):
			if region.intersects(regions[j]):
				return false
	return true

## Returns the one region containing the whole footprint, or -1. Adjacent
## regions still count as separate islands, so a footprint cannot bridge them.
static func footprint_region(origin: Vector2i, size: Vector2i, regions: Array[Rect2i]) -> int:
	if size.x <= 0 or size.y <= 0 or not regions_valid(regions):
		return -1
	var footprint := Rect2i(origin, size)
	for i in range(regions.size()):
		if regions[i].encloses(footprint):
			return i
	return -1

## Read-only audit. Missing / invalid coordinates or footprint sizes are
## unresolved, not defaulted to a potentially destructive guessed position.
## Conflicts refer to original array indices; no relocation is performed.
static func audit_saved_buildings(records: Array, regions: Array[Rect2i]) -> Dictionary:
	var result := {"regions_valid": regions_valid(regions), "issues": []}
	if not result["regions_valid"]:
		return result
	var occupied: Dictionary = {}
	for index in range(records.size()):
		var record: Variant = records[index]
		if not record is Dictionary:
			result["issues"].append({"index": index, "reason": "invalid_record"})
			continue
		var keys: Array[String] = ["grid_x", "grid_y", "size_x", "size_y"]
		var valid_fields: bool = true
		for key in keys:
			if not record.has(key) or not (record[key] is int or (record[key] is float and is_equal_approx(record[key], floor(record[key])))):
				valid_fields = false
				break
		if not valid_fields:
			result["issues"].append({"index": index, "reason": "missing_or_invalid_footprint"})
			continue
		var origin := Vector2i(int(record["grid_x"]), int(record["grid_y"]))
		var size := Vector2i(int(record["size_x"]), int(record["size_y"]))
		if size.x <= 0 or size.y <= 0:
			result["issues"].append({"index": index, "reason": "missing_or_invalid_footprint"})
			continue
		if footprint_region(origin, size, regions) < 0:
			result["issues"].append({"index": index, "reason": "outside_single_island"})
			continue
		var collisions: Dictionary = {}
		for x in range(origin.x, origin.x + size.x):
			for y in range(origin.y, origin.y + size.y):
				var cell := Vector2i(x, y)
				if occupied.has(cell):
					collisions[occupied[cell]] = true
				else:
					occupied[cell] = index
		if not collisions.is_empty():
			result["issues"].append({"index": index, "reason": "overlapping_footprint", "with_indices": collisions.keys()})
	return result
