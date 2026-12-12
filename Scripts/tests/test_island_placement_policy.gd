extends SceneTree
## Manual Godot test; no actual saves or scenes loaded.
const Policy = preload("res://Scripts/World/IslandPlacementPolicy.gd")
var failures: int = 0
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)
func _run() -> void:
	var regions: Array[Rect2i] = [Rect2i(0, 0, 6, 6), Rect2i(8, 0, 6, 6)]
	check(Policy.regions_valid(regions), "separate positive islands valid")
	check(Policy.footprint_region(Vector2i(0, 0), Vector2i(4, 4), regions) == 0, "4x4 fits island")
	check(Policy.footprint_region(Vector2i(5, 0), Vector2i(2, 2), regions) == -1, "footprint crossing edge rejected")
	check(Policy.footprint_region(Vector2i(6, 0), Vector2i.ONE, regions) == -1, "bridge gap rejected")
	var adjacent: Array[Rect2i] = [Rect2i(0, 0, 2, 2), Rect2i(2, 0, 2, 2)]
	check(Policy.footprint_region(Vector2i(1, 0), Vector2i(2, 1), adjacent) == -1, "cannot span islands")
	var overlapping: Array[Rect2i] = [Rect2i(0, 0, 2, 2), Rect2i(1, 1, 2, 2)]
	check(not Policy.regions_valid(overlapping), "overlapping regions invalid")
	var saved: Array = [
		{"grid_x": 0, "grid_y": 0, "size_x": 2, "size_y": 2, "current_level": 4},
		{"grid_x": 1, "grid_y": 1, "size_x": 1, "size_y": 1},
		{"grid_x": 6, "grid_y": 0, "size_x": 1, "size_y": 1},
		{"grid_x": 3, "grid_y": 3},
	]
	var original: Array = saved.duplicate(true)
	var audit: Dictionary = Policy.audit_saved_buildings(saved, regions)
	check(audit["issues"].size() == 3, "overlap, outside and missing size reported")
	check(saved == original, "audit never mutates existing save records")
	quit(1 if failures else 0)
