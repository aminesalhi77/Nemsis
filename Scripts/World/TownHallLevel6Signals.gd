extends Node2D
## Level 6 environmental effects. Coordinates refer to the 1312x1199 image.
## One detached front-facing dish searches; the remaining dishes stay static.
const DISH: Texture2D = preload("res://Assets/Buildings/TownHallColonial/Effects/Level06_Dish.png")
const DISH_HINGE := Vector2(712, 430)
const DISH_OFFSET := Vector2(-35, -49)
const WINDOWS: Array[Rect2] = [
	Rect2(605, 825, 18, 48), Rect2(660, 820, 34, 65),
	Rect2(727, 804, 17, 70), Rect2(768, 780, 19, 62), Rect2(813, 760, 10, 65),
	Rect2(605, 1000, 18, 62), Rect2(660, 1010, 34, 65),
	Rect2(727, 990, 17, 70), Rect2(768, 963, 19, 70), Rect2(813, 943, 10, 65),
	Rect2(926, 815, 10, 60), Rect2(926, 932, 10, 60),
	Rect2(997, 837, 15, 30), Rect2(1040, 819, 5, 25), Rect2(1088, 752, 9, 30),
	Rect2(997, 928, 10, 30), Rect2(1050, 938, 4, 25), Rect2(1090, 872, 10, 28),
	Rect2(330, 860, 6, 70), Rect2(294, 870, 5, 45), Rect2(375, 880, 18, 62),
]
const DISPLAY: PackedVector2Array = PackedVector2Array([
	Vector2(422, 606), Vector2(566, 663), Vector2(566, 778), Vector2(422, 717)
])

var _elapsed := 0.0
var _redraw_elapsed := 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	# Its detached dish must remain visible while the building is a ghost.
	visible = _building.current_level == 6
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
	# Sweep out, pause to receive data, then sweep back and listen again.
	var phase: float = fposmod(t, 13.0)
	if phase < 4.5:
		return lerpf(-1.0, 1.0, smoothstep(0.0, 4.5, phase))
	if phase < 6.0:
		return 1.0
	if phase < 10.5:
		return lerpf(1.0, -1.0, smoothstep(6.0, 10.5, phase))
	return -1.0

func _draw() -> void:
	if not _building:
		return
	if not _building.is_ghost:
		for i in range(WINDOWS.size()):
			var period: float = 17.0 + float((i * 7) % 13)
			var wave: float = sin(_elapsed * TAU / period + float((i * 11) % 31) * 0.2)
			var dim: float = smoothstep(-0.25, 0.4, wave)
			draw_rect(WINDOWS[i], Color(0.025, 0.12, 0.17, dim * 0.74))
		var display_pulse: float = 0.025 + 0.035 * (0.5 + 0.5 * sin(_elapsed * TAU / 6.0))
		draw_colored_polygon(DISPLAY, Color(0.3, 1.0, 1.0, display_pulse))
	# An eased 2D sweep with slight foreshortening, not a 3D rotation.
	var sweep: float = 0.0 if _building.is_ghost else _search_position(_elapsed)
	var angle: float = deg_to_rad(7.0) * sweep
	var width: float = 1.0 - 0.12 * absf(sweep)
	draw_set_transform(DISH_HINGE, angle, Vector2(width, 1.0))
	draw_texture(DISH, DISH_OFFSET)
	if not _building.is_ghost:
		var phase: float = fposmod(_elapsed, 13.0)
		if phase >= 4.5 and phase < 6.0:
			var t: float = (phase - 4.5) / 1.5
			var opacity: float = (1.0 - t) * 0.6
			var feed := Vector2(27, -8)
			draw_arc(feed, 8.0 + t * 19.0, -1.35, -0.15, 18, Color(0.42, 0.95, 1.0, opacity), 3.0, true)
			draw_arc(feed, 16.0 + t * 19.0, -1.35, -0.15, 18, Color(0.42, 0.95, 1.0, opacity * 0.6), 2.5, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
