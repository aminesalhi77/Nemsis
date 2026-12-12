extends SceneTree
## Manual isolated scene test. No actual building data or player saves.
const Scene = preload("res://Scenes/Prototype/FloatingIslandsPrototype.tscn")
var failures: int = 0
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)
func _run() -> void:
	var prototype = Scene.instantiate()
	root.add_child(prototype)
	await process_frame
	prototype._set_footprint(4)
	prototype._preview = {"island_id": "upper_left", "cell": Vector2i.ZERO}
	prototype._place_marker()
	check(prototype._occupied["upper_left"].size() == 16, "4x4 trial marker occupies 16 cells")
	prototype._preview = {"island_id": "front", "cell": Vector2i.ZERO}
	prototype._place_marker()
	check(prototype._occupied["front"].size() == 16, "same local tiles are independent on another island")
	prototype._preview = {"island_id": "right", "cell": Vector2i(4, 4)}
	prototype._place_marker()
	check(not prototype._occupied.has("right"), "marker cannot extend beyond island")
	prototype._clear_markers()
	check(prototype._occupied.is_empty(), "clear removes temporary markers")
	prototype.queue_free()
	quit(1 if failures else 0)
