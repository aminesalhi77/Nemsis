extends SceneTree
## Manual Godot test, isolated scene and no player save access.
const Backdrop = preload("res://Scripts/World/FloatingSpaceBackdrop.gd")
var failures: int = 0
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)
func _run() -> void:
	var background := Backdrop.new()
	background.field_size = Vector2(800, 450)
	root.add_child(background)
	await process_frame
	check(background.get_node_or_null("SpacePlate") != null, "space plate exists")
	check(background.get_node_or_null("BlinkingStars") != null, "star field exists")
	check(background.get_node_or_null("NearDriftingStars") != null, "second star layer exists")
	var nebula: Sprite2D = background.get_node_or_null("DriftingNebula") as Sprite2D
	check(nebula != null, "moving nebula layer exists")
	if nebula:
		var initial_nebula: Vector2 = nebula.position
		background._process(1.0)
		check(nebula.position != initial_nebula, "nebula layer moves")
	var ship: Node2D = background.get_node_or_null("DistantSpaceship") as Node2D
	check(ship != null and ship.get_node_or_null("EngineFX") != null, "separate ship and engine effect")
	var ship2: Node2D = background.get_node_or_null("DistantSpaceship2") as Node2D
	var ship3: Node2D = background.get_node_or_null("DistantSpaceship3") as Node2D
	check(ship2 != null and ship3 != null, "three ships exist")
	if ship2 and ship3:
		check(ship2.get_node_or_null("EngineFX") != null and ship3.get_node_or_null("EngineFX") != null, "every ship has an engine")
		var second_before: float = ship2.position.x
		var third_before: float = ship3.position.x
		background._process(1.0)
		check(not is_equal_approx(ship2.position.x - second_before, ship3.position.x - third_before), "ships move at different speeds")
	if ship:
		var before: float = ship.position.x
		background._process(1.0)
		check(ship.position.x > before, "ship moves to the right")
	background.queue_free()
	quit(1 if failures else 0)
