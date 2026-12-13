extends Node2D
## Level 9's windows, rising tower lights, hologram and searching upper-left dish.
const DISH: Texture2D = preload("res://Assets/Buildings/TownHallColonial/Effects/Level09_Dish.png")
const DISH_HINGE := Vector2(640, 264)
const DISH_OFFSET := Vector2(-48, -60)
const WINDOWS: Array[Rect2] = [
	Rect2(948, 604, 7, 21), Rect2(930, 628, 4, 22), Rect2(887, 631, 7, 21),
	Rect2(996, 760, 4, 32), Rect2(350, 784, 5, 20), Rect2(548, 787, 6, 20),
	Rect2(485, 815, 7, 20), Rect2(406, 816, 6, 20), Rect2(443, 831, 6, 21),
	Rect2(314, 934, 3, 31), Rect2(572, 952, 5, 32), Rect2(669, 966, 4, 32),
	Rect2(374, 970, 4, 31), Rect2(532, 971, 5, 32),
]

var _elapsed := 0.0
var _redraw_elapsed := 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	visible = _building.current_level == 9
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
			draw_rect(WINDOWS[i], Color(0.025, 0.12, 0.17, smoothstep(-0.25, 0.4, wave) * 0.76))
		# Short light packets move up the existing vertical cyan tower strips.
		var rise: float = fposmod(_elapsed / 4.5, 1.0)
		var left_y: float = lerpf(638.0, 503.0, rise)
		var right_y: float = lerpf(681.0, 512.0, rise)
		var edge_fade: float = smoothstep(0.0, 0.12, rise) * (1.0 - smoothstep(0.88, 1.0, rise))
		var light := Color(0.65, 1.0, 1.0, edge_fade * 0.45)
		draw_line(Vector2(608, left_y), Vector2(608, left_y - 12.0), light, 3.0, true)
		draw_line(Vector2(765, right_y), Vector2(765, right_y - 12.0), light, 3.0, true)
		# A narrow scanline and changing data marks stay within the printed display.
		var scan_y: float = lerpf(628.0, 683.0, fposmod(_elapsed / 5.5, 1.0))
		draw_line(Vector2(514, scan_y), Vector2(527, scan_y + 3.0), Color(0.55, 1.0, 1.0, 0.40), 2.0, true)
		var data_alpha: float = 0.14 + 0.12 * (0.5 + 0.5 * sin(_elapsed * TAU / 3.4))
		draw_line(Vector2(419, 619), Vector2(419, 650), Color(0.42, 0.95, 1.0, data_alpha), 2.0, true)
	var sweep: float = 0.0 if _building.is_ghost else _search_position(_elapsed)
	draw_set_transform(DISH_HINGE, deg_to_rad(7.0) * sweep, Vector2(1.0 - 0.12 * absf(sweep), 1.0))
	draw_texture(DISH, DISH_OFFSET)
	if not _building.is_ghost:
		var phase: float = fposmod(_elapsed, 14.0)
		if phase >= 5.0 and phase < 6.5:
			var t: float = (phase - 5.0) / 1.5
			var opacity: float = (1.0 - t) * 0.6
			var feed := Vector2(-32, -46)
			draw_arc(feed, 8.0 + t * 18.0, -3.0, -1.9, 18, Color(0.42, 0.95, 1.0, opacity), 3.0, true)
			draw_arc(feed, 16.0 + t * 18.0, -3.0, -1.9, 18, Color(0.42, 0.95, 1.0, opacity * 0.6), 2.5, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
