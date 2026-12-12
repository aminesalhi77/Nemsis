extends SceneTree
## Off-tree synthetic test: no live world, registration, saves or purchases.
const Adapter = preload("res://Scripts/World/IslandWorldAdapter.gd")
var failures: int = 0
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)
func _run() -> void:
	var world := WorldMap.new()
	var manager := BuildingManager.new()
	manager.world_map = world
	world.map_radius = 20
	check(world.is_footprint_on_map(Vector2i(19,19), Vector2i(2,2)), "ground boundary accepts fitting footprint")
	check(not world.is_footprint_on_map(Vector2i(20,20), Vector2i(2,2)), "ground boundary rejects overflow")
	check(not world.is_footprint_on_map(Vector2i.ZERO, Vector2i.ZERO), "zero footprint rejected")
	var islands: Array = [
		{"id":"a", "global_origin":Vector2i(0,0), "origin":Vector2(100,100), "axis_x":Vector2(32,16), "axis_y":Vector2(-32,16), "size":Vector2i(4,4)},
		{"id":"b", "global_origin":Vector2i(20,0), "origin":Vector2(600,100), "axis_x":Vector2(32,16), "axis_y":Vector2(-32,16), "size":Vector2i(4,4)}
	]
	var adapter := Adapter.new()
	check(adapter.configure(islands), "synthetic islands configured")
	world._island_placement_adapter = adapter
	check(manager.can_place_building(Vector2i(20,0), Vector2i(4,4)), "island outside old radius is buildable")
	check(not manager.can_place_building(Vector2i(4,0), Vector2i.ONE), "gap is not buildable")
	check(not manager.can_place_building(Vector2i(3,0), Vector2i(2,2)), "footprint cannot cross island edge")
	var building := Building.new()
	building.grid_position = Vector2i.ZERO
	manager.placed_buildings[Vector2i.ZERO] = building
	check(manager.can_expand_building(building, Vector2i(2,2)), "expansion can overlap owner's existing cell")
	var blocker := Node2D.new()
	manager.placed_buildings[Vector2i(1,1)] = blocker
	check(not manager.can_expand_building(building, Vector2i(2,2)), "expansion cannot cover another occupant")
	manager.placed_buildings.clear()
	blocker.free()
	building.free()
	manager.free()
	world.free()
	quit(1 if failures else 0)
