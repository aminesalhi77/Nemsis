extends Node2D
## Level 7 animated environmental accents, in source-image coordinates.
## One rooftop dish searches while the remaining dish artwork stays static.
const DISH: Texture2D = preload("res://Assets/Buildings/TownHallColonial/Effects/Level07_Dish.png")
const DISH_HINGE := Vector2(970, 296)
const DISH_OFFSET := Vector2(-32, -54)
const WINDOWS: Array[Rect2] = [
	Rect2(216, 658, 4, 26), Rect2(245, 675, 7, 28), Rect2(295, 704, 4, 26),
	Rect2(215, 771, 5, 26), Rect2(246, 786, 6, 29), Rect2(292, 819, 6, 30),
	Rect2(1074, 726, 7, 30), Rect2(1035, 754, 4, 27), Rect2(1007, 771, 4, 27),
	Rect2(1075, 837, 6, 30), Rect2(1035, 871, 4, 27), Rect2(1007, 888, 5, 27),
	Rect2(615, 873, 7, 30), Rect2(650, 889, 6, 29), Rect2(801, 893, 7, 30),
	Rect2(838, 878, 4, 25), Rect2(867, 861, 4, 27),
	Rect2(618, 986, 4, 26), Rect2(650, 1000, 6, 29), Rect2(801, 1004, 7, 29),
	Rect2(838, 993, 4, 28), Rect2(867, 976, 4, 27),
]
const SCREENS: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(523, 427), Vector2(571, 402), Vector2(571, 438), Vector2(523, 463)]),
	PackedVector2Array([Vector2(631, 386), Vector2(709, 386), Vector2(709, 416), Vector2(631, 416)]),
	PackedVector2Array([Vector2(767, 404), Vector2(815, 427), Vector2(815, 462), Vector2(767, 438)]),
]

var _elapsed := 0.0
var _redraw_elapsed := 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	# Keep the separated dish on move and placement previews, with effects paused.
	visible = _building.current_level == 7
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
			var period: float = 16.0 + float((i * 7) % 13)
			var wave: float = sin(_elapsed * TAU / period + float((i * 11) % 31) * 0.2)
			var dim: float = smoothstep(-0.25, 0.4, wave)
			draw_rect(WINDOWS[i], Color(0.025, 0.12, 0.17, dim * 0.76))
		for i in range(SCREENS.size()):
			# Soft independent dimming retains the original screen and dome art.
			var pulse: float = 0.06 + 0.15 * (0.5 + 0.5 * sin(_elapsed * TAU / (5.5 + i * 1.2) + i))
			draw_colored_polygon(SCREENS[i], Color(0.03, 0.20, 0.24, pulse))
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
			var feed := Vector2(42, -27)
			draw_arc(feed, 8.0 + t * 18.0, -1.35, -0.15, 18, Color(0.42, 0.95, 1.0, opacity), 3.0, true)
			draw_arc(feed, 16.0 + t * 18.0, -1.35, -0.15, 18, Color(0.42, 0.95, 1.0, opacity * 0.6), 2.5, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
