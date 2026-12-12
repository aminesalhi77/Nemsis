extends SceneTree
## Manual, isolated preflight tests: no user save, SceneTree gameplay or writes.
const Config = preload("res://Scripts/World/FloatingIslandLayout.gd")
const Adapter = preload("res://Scripts/World/IslandWorldAdapter.gd")
const Preflight = preload("res://Scripts/World/IslandMigrationPreflight.gd")
const Draft = preload("res://Scripts/World/IslandMigrationDraft.gd")
var failures: int = 0
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)
func _run() -> void:
	var grids: Array = Config.grids()
	var legacy: Array = [
		{"building_name":"TownHall", "scene_path":"res://Scenes/Buildings/TownHall.tscn", "grid_x":0, "grid_y":0, "size_x":4, "size_y":4, "current_level":8, "extra":{"stored":42}},
		{"building_name":"GoldMine", "scene_path":"res://Scenes/Buildings/GoldMine.tscn", "grid_x":8, "grid_y":0, "size_x":3, "size_y":3, "current_level":4}
	]
	var original: Array = legacy.duplicate(true)
	check(Preflight.inspect(legacy, grids)["complete"], "legacy records pass preflight")
	var proposal: Dictionary = Draft.create(legacy, grids)
	var copy: Dictionary = Draft.prepare_copy(legacy, grids, proposal, true)
	check(copy["ok"] and legacy == original, "proposal creates independent records")
	var adapter := Adapter.new()
	check(adapter.configure(grids), "island coordinate adapter valid")
	var converted: Array = copy["records"]
	for record: Dictionary in converted:
		var hit: Dictionary = adapter.local_to_global(record["island_id"], Vector2i(record["grid_x"], record["grid_y"]))
		record["grid_x"] = hit["cell"].x
		record["grid_y"] = hit["cell"].y
	check(Preflight.inspect_island_save(converted, grids)["ok"], "converted save passes island preflight")
	check(converted[0]["extra"]["stored"] == 42 and legacy == original, "migration preserves original and extra fields")
	var broken: Array = converted.duplicate(true)
	broken[1]["grid_x"] = broken[0]["grid_x"]
	broken[1]["grid_y"] = broken[0]["grid_y"]
	check(not Preflight.inspect_island_save(broken, grids)["ok"], "overlapping save rejected")
	var missing: Array = legacy.duplicate(true)
	missing[0]["scene_path"] = "res://missing.tscn"
	missing[0]["building_name"] = "NoSuchBuilding"
	check(not Preflight.inspect(missing, grids)["complete"], "missing scene rejects migration")
	quit(1 if failures else 0)
