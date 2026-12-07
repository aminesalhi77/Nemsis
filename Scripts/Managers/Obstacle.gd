extends Node2D
class_name Obstacle

signal cleared(obstacle: Obstacle, cell: Vector2i)

enum ObstacleType {
	ROCK,
	TREE
}

@export var obstacle_type: ObstacleType = ObstacleType.ROCK
@export var clear_cost: int = 50

var grid_position: Vector2i = Vector2i.ZERO
var _is_clearing: bool = false

func get_display_name() -> String:
	return "Ancient Boulder" if obstacle_type == ObstacleType.ROCK else "Elder Grove Tree"

func setup(type: ObstacleType, cell: Vector2i, world_pos: Vector2) -> void:
	obstacle_type = type
	grid_position = cell
	position = world_pos
	z_index = cell.x + cell.y + 1
	queue_redraw()

func clear_obstacle() -> void:
	if _is_clearing:
		return
	_is_clearing = true

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	tw.tween_property(self, "scale", Vector2(1.25, 0.4), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func():
		cleared.emit(self, grid_position)
		queue_free()
	)

func _draw() -> void:
	# Shadow ellipse on isometric grass tile
	draw_Set_shadow()
	if obstacle_type == ObstacleType.ROCK:
		_draw_rock()
	else:
		_draw_tree()

func draw_Set_shadow() -> void:
	var pts := PackedVector2Array()
	for i in range(16):
		var ang: float = (TAU * float(i)) / 16.0
		pts.append(Vector2(cos(ang) * 18.0, sin(ang) * 9.0 + 2.0))
	draw_colored_polygon(pts, Color(0.0, 0.0, 0.0, 0.28))

func _draw_rock() -> void:
	# Hand-painted style faceted boulder with glowing crystal vein
	var base_pts := PackedVector2Array([
		Vector2(-16, 2),
		Vector2(-12, -16),
		Vector2(-2, -24),
		Vector2(11, -18),
		Vector2(17, 1),
		Vector2(4, 7)
	])
	draw_colored_polygon(base_pts, Color("5a6270"))

	var highlight_pts := PackedVector2Array([
		Vector2(-12, -16),
		Vector2(-2, -24),
		Vector2(4, -12),
		Vector2(-6, -4)
	])
	draw_colored_polygon(highlight_pts, Color("7f8a9c"))

	var vein_pts := PackedVector2Array([
		Vector2(-3, -17),
		Vector2(2, -10),
		Vector2(-1, -2)
	])
	draw_polyline(vein_pts, Color("5ce1e6"), 2.0, true)

func _draw_tree() -> void:
	# Trunk
	var trunk := PackedVector2Array([
		Vector2(-4, 4),
		Vector2(-3, -14),
		Vector2(3, -14),
		Vector2(5, 4)
	])
	draw_colored_polygon(trunk, Color("5c3c24"))

	# Layered lush canopy
	draw_circle(Vector2(0, -24), 14.0, Color("245c2a"))
	draw_circle(Vector2(-7, -20), 10.0, Color("2e7536"))
	draw_circle(Vector2(7, -19), 10.0, Color("286630"))
	draw_circle(Vector2(0, -30), 10.5, Color("3c9445"))
