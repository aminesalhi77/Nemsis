extends Node2D
## Level 4 civic lights and one scanning rooftop dish. Coordinates are in the
## 1312x1199 artwork; the other dishes remain part of the static illustration.
const DISH: Texture2D = preload("res://Assets/Buildings/TownHallColonial/Effects/Level04_Dish.png")
const DISH_HINGE := Vector2(760, 385)
const DISH_OFFSET := Vector2(-8, -58)
# Restrict the darkening overlays to the inner glass, preserving window frames.
const WINDOWS: Array[Rect2] = [
	Rect2(228, 545, 10, 28), Rect2(285, 576, 9, 29), Rect2(342, 607, 8, 27),
	Rect2(229, 663, 9, 27), Rect2(289, 694, 6, 27), Rect2(342, 725, 8, 27),
	Rect2(232, 781, 6, 30), Rect2(289, 812, 6, 29), Rect2(344, 843, 7, 27),
	Rect2(436, 555, 10, 30), Rect2(440, 676, 7, 29),
	Rect2(604, 644, 8, 31), Rect2(604, 765, 8, 31),
	Rect2(730, 647, 13, 33), Rect2(796, 610, 13, 32), Rect2(862, 572, 13, 33),
	Rect2(730, 770, 13, 33), Rect2(796, 733, 13, 32), Rect2(864, 695, 13, 32),
	Rect2(730, 894, 13, 33), Rect2(796, 856, 13, 32), Rect2(862, 817, 13, 32),
	Rect2(730, 1011, 13, 33), Rect2(800, 973, 13, 32), Rect2(864, 936, 13, 32),
	Rect2(957, 630, 7, 28), Rect2(1015, 596, 6, 27), Rect2(1074, 562, 6, 27),
	Rect2(958, 754, 12, 33), Rect2(1016, 721, 12, 32), Rect2(1075, 686, 12, 32),
	Rect2(958, 876, 12, 33), Rect2(1016, 841, 12, 32), Rect2(1074, 803, 6, 28),
]

var _elapsed := 0.0
var _redraw_elapsed := 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	# The separated dish must still appear on a placement/move preview.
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
	if _redraw_elapsed >= 0.1:
		_redraw_elapsed = fmod(_redraw_elapsed, 0.1)
		queue_redraw()

func _draw() -> void:
	if not _building:
		return
	if not _building.is_ghost:
		for i in range(WINDOWS.size()):
			# Offset adjacent rooms, with slightly different cycle lengths.
			var period: float = 15.0 + float((i * 7) % 13)
			var wave: float = sin(_elapsed * TAU / period + float((i * 11) % 31) * 0.2)
			var dim: float = smoothstep(-0.25, 0.4, wave)
			draw_rect(WINDOWS[i], Color(0.10, 0.065, 0.055, dim * 0.85))
	# Move only the detached dish, pivoting about the stationary mount.
	var angle: float = deg_to_rad(5.0) * sin(_elapsed * TAU / 11.0)
	draw_set_transform(DISH_HINGE, angle, Vector2.ONE)
	draw_texture(DISH, DISH_OFFSET)
	if not _building.is_ghost:
		var burst: float = fposmod(_elapsed, 11.0)
		if burst >= 2.1 and burst < 3.7:
			var t: float = (burst - 2.1) / 1.6
			var opacity: float = (1.0 - t) * 0.6
			var feed := Vector2(56, -35)
			draw_arc(feed, 9.0 + t * 18.0, -1.3, -0.15, 18, Color(0.42, 0.95, 1.0, opacity), 3.0, true)
			draw_arc(feed, 17.0 + t * 18.0, -1.3, -0.15, 18, Color(0.42, 0.95, 1.0, opacity * 0.6), 2.5, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
