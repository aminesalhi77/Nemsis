extends SceneTree
## Synthetic data only; no nodes, saves or migration are touched.
const Fine = preload("res://Scripts/World/IslandFineGridDraft.gd")
const Layout = preload("res://Scripts/World/FloatingIslandLayout.gd")
const Preflight = preload("res://Scripts/World/IslandMigrationPreflight.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var islands: Array = Layout.grids()
	var records: Array = [{"grid_x": 1, "grid_y": 1, "size_x": 2, "size_y": 2, "stored_gold": 77, "extra": {"x": 1}}, {"grid_x": 21, "grid_y": 0, "size_x": 2, "size_y": 2}]
	var originals: Array = records.duplicate(true)
	var result: Dictionary = Fine.prepare(records, islands)
	check(result["ok"], "valid records produce a draft")
	if result["ok"]:
		check(result["records"][0]["grid_x"] == 2 and result["records"][0]["size_x"] == 4, "first island scaled")
		check(result["records"][1]["grid_x"] == 22, "global origin is not multiplied")
		check(result["records"][0]["stored_gold"] == 77, "other fields retained")
		check(result["records"][0]["fine_footprint_factor"] == 2, "legacy growth factor recorded")
		result["records"][0]["extra"]["x"] = 9
		check(records == originals, "input remains unchanged")
	var overlap: Array = [originals[0], originals[0].duplicate(true)]
	check(Fine.prepare(overlap, islands)["reason"] == "overlapping_footprints", "overlaps fail closed")
	check(Fine.prepare([{"grid_x": 7, "grid_y": 7, "size_x": 2, "size_y": 2}], islands)["reason"] == "outside_island", "outside footprint fails")
	check(Fine.prepare([{"grid_x": 0.5, "grid_y": 0, "size_x": 1, "size_y": 1}], islands)["reason"] == "invalid_footprint", "fractional coordinate fails")
	var tagged: Array = originals.duplicate(true)
	tagged[0]["fine_footprint_factor"] = 2
	check(Fine.prepare(tagged, islands)["reason"] == "already_converted", "repeat conversion rejected")
	var odd: Dictionary = {"grid_x": 0, "grid_y": 0, "size_x": 3, "size_y": 4, "fine_footprint_factor": 2}
	check(Preflight.inspect_island_save([odd], Fine.refine_layout(islands), "floating_islands_v2")["reason"] == "invalid_fine_footprint_factor", "odd converted footprint rejected")
	var conflict: Array = islands.duplicate(true)
	conflict[1]["global_origin"] = Vector2i(10, 0)
	check(Fine.refine_layout(conflict).is_empty(), "overlapping namespaces fail")
	quit(1 if failures else 0)
