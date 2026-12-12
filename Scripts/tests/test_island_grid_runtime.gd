extends SceneTree
## Isolated in-memory test; no save manager, scene or user data.
const Runtime = preload("res://Scripts/World/IslandGridRuntime.gd")
var failures: int = 0
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)
func _run() -> void:
	var islands: Array = [
		{"id":"a", "origin":Vector2.ZERO, "axis_x":Vector2(32,16), "axis_y":Vector2(-32,16), "size":Vector2i(6,6)},
		{"id":"b", "origin":Vector2(600,0), "axis_x":Vector2(32,16), "axis_y":Vector2(-32,16), "size":Vector2i(6,6)}
	]
	var runtime := Runtime.new()
	check(runtime.configure(islands), "valid grids configure")
	check(runtime.set_footprint("first", "a", Vector2i.ZERO, Vector2i(2,2)), "place footprint")
	check(runtime.set_footprint("second", "a", Vector2i(3,0), Vector2i(2,2)), "place neighbor")
	var before: Dictionary = runtime.occupancy_snapshot()
	check(not runtime.set_footprint("first", "a", Vector2i(2,0), Vector2i(2,2)), "overlapping move rejected")
	check(before == runtime.occupancy_snapshot(), "invalid move does not alter occupancy")
	check(not runtime.set_footprint("first", "a", Vector2i.ZERO, Vector2i(4,4)), "blocked expansion rejected")
	check(before == runtime.occupancy_snapshot(), "invalid expansion keeps old footprint")
	check(runtime.set_footprint("first", "b", Vector2i.ZERO, Vector2i(4,4)), "move and expand to another island")
	check(not runtime.occupancy_snapshot()["a"].has(Vector2i.ZERO), "successful move releases old cells")
	check(runtime.occupancy_snapshot()["b"].size() == 16, "successful expansion reserves all new cells")
	var detached: Dictionary = runtime.entries_snapshot()
	detached.clear()
	check(not runtime.entries_snapshot().is_empty(), "snapshot cannot mutate runtime")
	check(runtime.remove("first") and not runtime.occupancy_snapshot().has("b"), "remove clears owned cells")
	quit(1 if failures else 0)
