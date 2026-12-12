extends SceneTree
## Geometry-only example grids. No real artwork, saves or scenes are modified.
const Grids = preload("res://Scripts/World/SeparateIslandGrids.gd")
var failures: int = 0
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)
func _run() -> void:
	var islands: Array = [
		{"id": "one", "origin": Vector2(100, 100), "axis_x": Vector2(32, 16), "axis_y": Vector2(-32, 16), "size": Vector2i(6, 6)},
		{"id": "two", "origin": Vector2(600, 100), "axis_x": Vector2(32, 16), "axis_y": Vector2(-32, 16), "size": Vector2i(6, 6)}
	]
	check(Grids.layout_valid(islands), "island grids have distinct identifiers")
	var point: Vector2 = Grids.cell_corner(islands[1], Vector2i(2, 3)) + Vector2(0, 16)
	var hit: Dictionary = Grids.locate_point(point, islands)
	check(hit.get("island_id") == "two" and hit.get("cell") == Vector2i(2, 3), "hit resolves island-local cell")
	check(Grids.locate_point(Vector2(350, 100), islands).is_empty(), "gap is not a tile")
	var occupied := {"one": {Vector2i(0, 0): true}}
	check(not Grids.can_place("one", Vector2i.ZERO, Vector2i.ONE, islands, occupied), "first island cell occupied")
	check(Grids.can_place("two", Vector2i.ZERO, Vector2i.ONE, islands, occupied), "same local cell on second island is free")
	check(not Grids.can_place("two", Vector2i(4, 4), Vector2i(4, 4), islands, occupied), "footprint cannot cross island edge")
	check(Grids.can_place("two", Vector2i(2, 2), Vector2i(4, 4), islands, occupied), "4x4 footprint fits")
	var irregular: Dictionary = islands[0].duplicate(true)
	irregular["allowed_cells"] = {Vector2i(0, 0): true, Vector2i(1, 0): true, Vector2i(0, 1): true}
	var masked: Array = [irregular]
	check(Grids.layout_valid(masked), "valid sparse island mask")
	check(Grids.can_place("one", Vector2i.ZERO, Vector2i.ONE, masked, {}), "allowed tile usable")
	check(not Grids.can_place("one", Vector2i.ZERO, Vector2i(2, 2), masked, {}), "footprint cannot cover a masked tile")
	var hole_point: Vector2 = Grids.cell_corner(irregular, Vector2i(1, 1)) + Vector2(0, 16)
	check(Grids.locate_point(hole_point, masked).is_empty(), "masked tile cannot be selected")
	irregular["allowed_cells"][Vector2i(8, 8)] = true
	check(not Grids.layout_valid(masked), "out of bounds mask fails closed")
	var overlap: Array = [islands[0], islands[0].duplicate()]
	overlap[1]["id"] = "another"
	check(Grids.locate_point(Vector2(100, 110), overlap).is_empty(), "ambiguous projection is rejected")
	quit(1 if failures else 0)
