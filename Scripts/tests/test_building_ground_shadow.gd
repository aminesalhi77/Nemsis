extends SceneTree
## Isolated geometry test: no buildings or player saves are loaded.
const Shadow = preload("res://Scripts/Managers/BuildingGroundShadow.gd")
var failures: int = 0
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)
func _run() -> void:
	var shadow := Shadow.new()
	root.add_child(shadow)
	var tile := Vector2(64.0, 44.0)
	shadow.configure(Vector2i(2, 2), tile)
	var small: Vector2 = shadow.half_extents
	check(shadow.position == Vector2(0, -44), "2x2 shadow centers on footprint")
	shadow.configure(Vector2i(2, 2), tile, 0.75)
	check(shadow.half_extents.is_equal_approx(small * 0.75), "island shadow follows visual scale")
	check(shadow.position == Vector2(0, -44), "visual scaling preserves shadow anchor")
	shadow.configure(Vector2i(4, 4), tile)
	check(shadow.half_extents.x > small.x and shadow.half_extents.y > small.y, "larger footprint has larger shadow")
	shadow.configure(Vector2i(3, 1), tile)
	var first_x: float = shadow.position.x
	shadow.configure(Vector2i(1, 3), tile)
	check(first_x < 0 and shadow.position.x > 0, "rotation changes rectangular shadow center")
	shadow.queue_free()
	quit(1 if failures else 0)
