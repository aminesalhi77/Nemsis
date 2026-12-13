extends Node2D
## Level 5 cosmetic effects in the 1312x1199 source artwork's coordinates.
## The small right-side dish scans around a fixed hinge; other dishes are static.
const DISH: Texture2D = preload("res://Assets/Buildings/TownHallColonial/Effects/Level05_Dish.png")
const DISH_HINGE := Vector2(855, 488)
const DISH_OFFSET := Vector2(-10, -39)
const WINDOWS: Array[Rect2] = [
	Rect2(188, 726, 8, 22), Rect2(224, 745, 8, 22), Rect2(261, 765, 8, 22),
	Rect2(188, 802, 8, 22), Rect2(224, 822, 8, 22), Rect2(261, 842, 8, 22),
	Rect2(394, 723, 8, 24), Rect2(464, 713, 8, 19),
	Rect2(658, 712, 6, 40), Rect2(658, 764, 6, 40),
	Rect2(648, 964, 8, 21), Rect2(685, 983, 8, 22), Rect2(721, 1002, 8, 22),
	Rect2(648, 1040, 8, 23), Rect2(685, 1059, 8, 23), Rect2(721, 1079, 8, 22),
	Rect2(812, 983, 13, 20), Rect2(839, 971, 7, 20), Rect2(924, 917, 6, 20),
	Rect2(812, 1058, 13, 20), Rect2(839, 1046, 7, 20),
	Rect2(1118, 795, 7, 20), Rect2(1076, 821, 7, 20),
	Rect2(1118, 870, 7, 20), Rect2(1076, 896, 7, 20),
]

var _elapsed := 0.0
var _redraw_elapsed := 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	# A ghost still needs its detached dish; pause motion and effects there.
	visible = _building.current_level == 5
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
	# 12-second scan: sweep, listen, sweep back, listen. Smooth easing keeps
	# the dish attached and provides a real pause at each end of the search.
	var phase: float = fposmod(t, 12.0)
	if phase < 4.0:
		return lerpf(-1.0, 1.0, smoothstep(0.0, 4.0, phase))
	if phase < 5.5:
		return 1.0
	if phase < 9.5:
		return lerpf(1.0, -1.0, smoothstep(5.5, 9.5, phase))
	return -1.0

func _draw() -> void:
	if not _building:
		return
	if not _building.is_ghost:
		for i in range(WINDOWS.size()):
			var period: float = 15.0 + float((i * 7) % 14)
			var wave: float = sin(_elapsed * TAU / period + float((i * 13) % 29) * 0.22)
			var dim: float = smoothstep(-0.25, 0.4, wave)
			draw_rect(WINDOWS[i], Color(0.025, 0.12, 0.17, dim * 0.82))
	# 2D approximation of a search sweep: subtle rotation and horizontal
	# foreshortening, not a physically reconstructed three-dimensional dish.
	var sweep: float = 0.0 if _building.is_ghost else _search_position(_elapsed)
	var angle: float = deg_to_rad(9.0) * sweep
	var width: float = 1.0 - 0.14 * absf(sweep)
	draw_set_transform(DISH_HINGE, angle, Vector2(width, 1.0))
	draw_texture(DISH, DISH_OFFSET)
	if not _building.is_ghost:
		# Signal pulses only while listening at the positive sweep limit.
		var phase: float = fposmod(_elapsed, 12.0)
		if phase >= 4.0 and phase < 5.5:
			var t: float = (phase - 4.0) / 1.5
			var opacity: float = (1.0 - t) * 0.6
			var feed := Vector2(24, -31)
			draw_arc(feed, 8.0 + t * 18.0, -1.35, -0.15, 18, Color(0.42, 0.95, 1.0, opacity), 3.0, true)
			draw_arc(feed, 15.0 + t * 18.0, -1.35, -0.15, 18, Color(0.42, 0.95, 1.0, opacity * 0.6), 2.5, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
