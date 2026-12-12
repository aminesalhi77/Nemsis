extends SceneTree
## Manual scene-property test. Packed scenes remain outside the tree, so no
## building registration or save writes occur.
const HallScene = preload("res://Scenes/Buildings/TownHall.tscn")
const MineScene = preload("res://Scenes/Buildings/GoldMine.tscn")
var failures: int = 0
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)
func _run() -> void:
	for packed: PackedScene in [HallScene, MineScene]:
		var building: Building = packed.instantiate() as Building
		check(building.max_level == 10, "growing building supports all ten levels")
		check(building.footprint_for_level(3) == Vector2i(2,2), "level 3 stays 2x2")
		check(building.footprint_for_level(4) == Vector2i(3,3), "level 4 grows to 3x3")
		check(building.footprint_for_level(8) == Vector2i(4,4), "level 8 grows to 4x4")
		building.apply_saved_state({"current_level": 9, "size_x": 4, "size_y": 4})
		check(building.current_level == 9, "level 9 saved state is not clamped to 3")
		building.free()
	quit(1 if failures else 0)
