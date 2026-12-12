extends SceneTree
## Synthetic grids only; no actual map or saves.
const Adapter = preload("res://Scripts/World/IslandWorldAdapter.gd")
var failures: int = 0
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)
func _run() -> void:
	var islands: Array = [
		{"id":"a", "global_origin":Vector2i(-10,-10), "origin":Vector2(100,100), "axis_x":Vector2(32,16), "axis_y":Vector2(-32,16), "size":Vector2i(4,4)},
		{"id":"b", "global_origin":Vector2i(20,0), "origin":Vector2(600,100), "axis_x":Vector2(32,16), "axis_y":Vector2(-32,16), "size":Vector2i(4,4)}
	]
	var adapter := Adapter.new()
	check(adapter.configure(islands), "disjoint island coordinates accepted")
	var global: Vector2i = adapter.local_to_global("b", Vector2i(2,1))["cell"]
	check(global == Vector2i(22,1), "island local converts to global")
	check(adapter.global_to_local(global)["island_id"] == "b", "global cell resolves island")
	var center: Vector2 = adapter.global_to_art_center(global)["point"]
	check(adapter.art_to_global(center)["cell"] == global, "art point roundtrips at tile center")
	check(adapter.art_to_global(Vector2(350,100)).is_empty(), "art gap is invalid")
	check(adapter.global_to_local(Vector2i.ZERO).is_empty(), "global gap is invalid")
	check(not adapter.footprint_fits(Vector2i(23,3), Vector2i(2,2)), "footprint cannot cross edge")
	var overlapping: Array = islands.duplicate(true)
	overlapping[1]["global_origin"] = Vector2i(-9,-9)
	check(not adapter.configure(overlapping), "overlapping global regions rejected")
	var masked: Array = islands.duplicate(true)
	masked[0]["allowed_cells"] = {Vector2i.ZERO: true}
	var masked_adapter := Adapter.new()
	check(masked_adapter.configure(masked), "masked island config accepted")
	check(masked_adapter.global_to_local(Vector2i(-9,-10)).is_empty(), "masked global cell rejected")
	quit(1 if failures else 0)
