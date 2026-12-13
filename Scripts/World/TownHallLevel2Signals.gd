extends Node2D
## Level 2 environmental effects, in the 1312x1199 source image coordinates.
## The upper dish is a separate raster piece; its back is transparent sky and
## its small mounting point stays on the original mast. Timing is cosmetic.
const DISH: Texture2D = preload("res://Assets/Buildings/TownHallColonial/Effects/Level02_Dish.png")
const DISH_HINGE := Vector2(670, 250)
const DISH_OFFSET := Vector2(-10, -60)
const WINDOWS: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(348, 646), Vector2(364, 652), Vector2(364, 691), Vector2(348, 685)]),
	PackedVector2Array([Vector2(587, 771), Vector2(602, 777), Vector2(602, 819), Vector2(587, 813)]),
	PackedVector2Array([Vector2(768, 773), Vector2(783, 767), Vector2(783, 811), Vector2(768, 817)]),
	PackedVector2Array([Vector2(860, 720), Vector2(875, 714), Vector2(875, 757), Vector2(860, 763)]),
	PackedVector2Array([Vector2(953, 667), Vector2(968, 660), Vector2(968, 703), Vector2(953, 710)]),
	PackedVector2Array([Vector2(768, 944), Vector2(783, 938), Vector2(783, 981), Vector2(768, 987)]),
	PackedVector2Array([Vector2(860, 891), Vector2(875, 885), Vector2(875, 928), Vector2(860, 934)]),
	PackedVector2Array([Vector2(953, 839), Vector2(968, 832), Vector2(968, 875), Vector2(953, 881)]),
]
const PERIODS: Array[float] = [15.0, 20.0, 17.0, 23.0, 19.0, 25.0, 16.0, 22.0]
const PHASES: Array[float] = [1.4, 4.1, 0.7, 2.7, 5.4, 1.7, 3.6, 0.3]

var _elapsed := 0.0
var _redraw_elapsed := 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	# Keep the detached dish visible during placement/movement, but pause all
	# effects there; otherwise the level 2 ghost would be missing its dish.
	visible = _building.current_level == 2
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
			var wave: float = sin(_elapsed * TAU / PERIODS[i] + PHASES[i])
			var dim: float = smoothstep(-0.25, 0.4, wave)
			draw_colored_polygon(WINDOWS[i], Color(0.10, 0.065, 0.055, dim * 0.88))
	# A gentle oscillation around the fixed mast hinge; no full 360-degree spin.
	var angle: float = deg_to_rad(7.0) * sin(_elapsed * TAU / 9.0)
	draw_set_transform(DISH_HINGE, angle, Vector2.ONE)
	draw_texture(DISH, DISH_OFFSET)
	if not _building.is_ghost:
		# Short signal burst near a scan extreme; two expanding arcs fade out.
		var burst: float = fposmod(_elapsed, 9.0)
		if burst >= 1.8 and burst < 3.4:
			var t: float = (burst - 1.8) / 1.6
			var opacity: float = (1.0 - t) * 0.65
			var feed := Vector2(43, -38)
			draw_arc(feed, 9.0 + t * 20.0, -1.3, -0.15, 18, Color(0.42, 0.95, 1.0, opacity), 3.0, true)
			draw_arc(feed, 17.0 + t * 20.0, -1.3, -0.15, 18, Color(0.42, 0.95, 1.0, opacity * 0.6), 2.5, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
