extends Node2D
## Level 8's dome, windows, and searching dish; image coordinates 1312x1199.
const DISH: Texture2D = preload("res://Assets/Buildings/TownHallColonial/Effects/Level08_Dish.png")
const DISH_HINGE := Vector2(608, 246)
const DISH_OFFSET := Vector2(-45, -51)
const WINDOWS: Array[Rect2] = [
	Rect2(230, 641, 4, 18), Rect2(269, 664, 5, 17), Rect2(306, 688, 8, 17),
	Rect2(230, 724, 4, 18), Rect2(266, 747, 7, 18), Rect2(306, 771, 8, 17),
	Rect2(227, 807, 7, 18), Rect2(269, 831, 5, 18), Rect2(307, 855, 7, 16),
	Rect2(1079, 641, 7, 17), Rect2(1039, 664, 7, 17), Rect2(999, 687, 6, 17),
	Rect2(1078, 724, 4, 17), Rect2(1039, 747, 7, 18), Rect2(998, 771, 8, 16),
	Rect2(1078, 808, 4, 17), Rect2(1039, 832, 7, 17), Rect2(998, 856, 4, 15),
	Rect2(435, 790, 8, 15), Rect2(435, 813, 8, 22), Rect2(435, 881, 8, 15),
	Rect2(868, 790, 8, 13), Rect2(868, 813, 8, 22), Rect2(868, 881, 8, 14),
]

var _elapsed := 0.0
var _redraw_elapsed := 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	# A moved building's ghost must still show its separated dish.
	visible = _building.current_level == 8
	if not visible or not is_visible_in_tree() or not _sprite.texture:
		return
	var mirrored: float = -1.0 if _sprite.flip_h else 1.0
	var origin: Vector2 = _sprite.offset - Vector2(_sprite.texture.get_size()) * 0.5
	position = Vector2(origin.x * mirrored, origin.y)
	scale = Vector2(mirrored, 1.0)
	if not _building.is_ghost:
		_elapsed += delta
	_redraw_elapsed += delta
	if _redraw_elapsed >= 0.1:
		_redraw_elapsed = fmod(_redraw_elapsed, 0.1)
		queue_redraw()

func _search_position(t: float) -> float:
	var phase: float = fposmod(t, 14.0)
	if phase < 5.0:
		return lerpf(-1.0, 1.0, smoothstep(0.0, 5.0, phase))
	if phase < 6.5:
		return 1.0
	if phase < 11.5:
		return lerpf(1.0, -1.0, smoothstep(6.5, 11.5, phase))
	return -1.0

func _draw() -> void:
	if not _building:
		return
	if not _building.is_ghost:
		for i in range(WINDOWS.size()):
			var period: float = 17.0 + float((i * 7) % 14)
			var wave: float = sin(_elapsed * TAU / period + float((i * 11) % 31) * 0.2)
			var dim: float = smoothstep(-0.25, 0.4, wave)
			draw_rect(WINDOWS[i], Color(0.025, 0.12, 0.17, dim * 0.76))
		# Small, soft light inside the glass rather than a flashing whole dome.
		var glow: float = 0.03 + 0.035 * (0.5 + 0.5 * sin(_elapsed * TAU / 7.0))
		draw_set_transform(Vector2(654, 601), 0.0, Vector2(1.7, 0.55))
		draw_circle(Vector2.ZERO, 48.0, Color(0.28, 0.95, 1.0, glow))
		draw_circle(Vector2.ZERO, 27.0, Color(0.50, 1.0, 1.0, glow * 0.75))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var sweep: float = 0.0 if _building.is_ghost else _search_position(_elapsed)
	var angle: float = deg_to_rad(7.0) * sweep
	var width: float = 1.0 - 0.12 * absf(sweep)
	draw_set_transform(DISH_HINGE, angle, Vector2(width, 1.0))
	draw_texture(DISH, DISH_OFFSET)
	if not _building.is_ghost:
		var phase: float = fposmod(_elapsed, 14.0)
		if phase >= 5.0 and phase < 6.5:
			var t: float = (phase - 5.0) / 1.5
			var opacity: float = (1.0 - t) * 0.6
			# This dish faces toward the upper left.
			var feed := Vector2(-23, -13)
			draw_arc(feed, 8.0 + t * 18.0, -3.0, -1.9, 18, Color(0.42, 0.95, 1.0, opacity), 3.0, true)
			draw_arc(feed, 16.0 + t * 18.0, -3.0, -1.9, 18, Color(0.42, 0.95, 1.0, opacity * 0.6), 2.5, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
