extends Node2D
## Level 4 cutting head, lights, ore and exhaust, in source-image coordinates.
const CUTTER: Texture2D = preload("res://Assets/Buildings/GoldMineSpace/Effects/Level04_Cutter.png")
const CUTTER_PIVOT := Vector2(358, 549)
const CUTTER_OFFSET := Vector2(-78, -15)
const LIGHTS: Array[Rect2] = [
	Rect2(715, 334, 20, 8), Rect2(812, 285, 20, 8),
	Rect2(866, 291, 20, 8), Rect2(900, 241, 20, 8),
]
var _elapsed := 0.0
var _redraw_elapsed := 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	# The separated head must remain visible and stationary on placement ghosts.
	visible = _building.current_level == 4
	if not visible or not is_visible_in_tree() or not _sprite.texture:
		return
	var mirrored: float = -1.0 if _sprite.flip_h else 1.0
	var origin: Vector2 = _sprite.offset - Vector2(_sprite.texture.get_size()) * 0.5
	position = Vector2(origin.x * mirrored, origin.y)
	scale = Vector2(mirrored, 1.0)
	if not _building.is_ghost:
		_elapsed += delta
	_redraw_elapsed += delta
	if _redraw_elapsed >= 0.066:
		_redraw_elapsed = fmod(_redraw_elapsed, 0.066)
		queue_redraw()

func _draw() -> void:
	if not _building:
		return
	# Small 2D rocking and vibration keep the head attached to its motor;
	# the support arms and the drill housing are fixed in the base image.
	var angle: float = 0.0 if _building.is_ghost else sin(_elapsed * TAU / 2.4) * deg_to_rad(1.2)
	var vibration: float = 0.0 if _building.is_ghost else sin(_elapsed * TAU / 0.48) * 0.5
	draw_set_transform(CUTTER_PIVOT + Vector2(0, vibration), angle, Vector2.ONE)
	draw_texture(CUTTER, CUTTER_OFFSET)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _building.is_ghost:
		return
	for i in range(LIGHTS.size()):
		var wave: float = sin(_elapsed * TAU / (7.0 + float(i)) + float(i) * 1.6)
		draw_rect(LIGHTS[i], Color(0.015, 0.12, 0.14, smoothstep(-0.35, 0.45, wave) * 0.70))
	# Small moving ore pieces travel down the chute, over existing baked ore.
	for i in range(2):
		var t: float = fposmod(_elapsed / 2.6 + float(i) * 0.5, 1.0)
		var fade: float = smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.80, 1.0, t))
		var p := Vector2(887.0 + 35.0 * t, 360.0 + 30.0 * t)
		var ore := PackedVector2Array([p + Vector2(-4,-2), p + Vector2(1,-5), p + Vector2(5,-2), p + Vector2(4,2), p + Vector2(-2,3)])
		draw_colored_polygon(ore, Color(1.0, 0.74, 0.27, fade * 0.8))
	# Each puff rises from one of the two real roof exhausts, fading quickly.
	for i in range(4):
		var t: float = fposmod(_elapsed / 6.0 + float(i) / 4.0, 1.0)
		var mouth := Vector2(829, 39) if i % 2 == 0 else Vector2(864, 51)
		var p := mouth + Vector2(sin(t * 4.0 + float(i)) * 7.0, -45.0 * t)
		draw_circle(p, 3.0 + 9.0 * t, Color(0.68, 0.69, 0.67, sin(t * PI) * 0.13))
	for i in range(2):
		var t: float = fposmod(_elapsed / 4.5 + float(i) * 0.5, 1.0)
		var p := Vector2(338.0 - 13.0 * t, 648.0 - 16.0 * t)
		draw_circle(p, 3.0 + 5.0 * t, Color(0.68, 0.62, 0.50, sin(t * PI) * 0.11))
