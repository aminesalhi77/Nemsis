extends Node2D
## Level 7 ore handling and refining lights in source-image coordinates.
const LIGHTS: Array[Rect2] = [
	Rect2(620, 207, 6, 25), Rect2(691, 326, 9, 20),
	Rect2(413, 432, 12, 9), Rect2(439, 423, 12, 15),
]
const PIPE_A: PackedVector2Array = PackedVector2Array([
	Vector2(557, 532), Vector2(570, 538), Vector2(585, 540), Vector2(600, 536), Vector2(614, 530),
])
const PIPE_B: PackedVector2Array = PackedVector2Array([
	Vector2(542, 584), Vector2(557, 592), Vector2(575, 598), Vector2(593, 594), Vector2(610, 584),
])
var _elapsed := 0.0
var _redraw_elapsed := 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	visible = _building.current_level == 7 and not _building.is_ghost
	if not visible or not is_visible_in_tree() or not _sprite.texture:
		return
	var mirrored: float = -1.0 if _sprite.flip_h else 1.0
	var origin: Vector2 = _sprite.offset - Vector2(_sprite.texture.get_size()) * 0.5
	position = Vector2(origin.x * mirrored, origin.y)
	scale = Vector2(mirrored, 1.0)
	_elapsed += delta
	_redraw_elapsed += delta
	if _redraw_elapsed >= 0.066:
		_redraw_elapsed = fmod(_redraw_elapsed, 0.066)
		queue_redraw()

func _point_on_path(points: PackedVector2Array, t: float) -> Vector2:
	var scaled: float = clampf(t, 0.0, 0.9999) * float(points.size() - 1)
	var segment: int = mini(int(scaled), points.size() - 2)
	return points[segment].lerp(points[segment + 1], scaled - float(segment))

func _draw() -> void:
	if not _building or _building.is_ghost:
		return
	for i in range(LIGHTS.size()):
		var wave: float = sin(_elapsed * TAU / (6.4 + float(i) * 1.1) + float(i) * 1.7)
		draw_rect(LIGHTS[i], Color(0.02, 0.12, 0.14, smoothstep(-0.35, 0.45, wave) * 0.7))
	# Small extra ore moves downhill across the painted conveyor. The larger
	# original nuggets remain baked in place, avoiding a damaged belt repair.
	for i in range(3):
		var t: float = fposmod(_elapsed / 4.7 + float(i) / 3.0, 1.0)
		var fade: float = smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.82, 1.0, t))
		var p := Vector2(390.0 + 145.0 * t, 161.0 + 74.0 * t)
		var ore := PackedVector2Array([p + Vector2(-3,-2), p + Vector2(1,-4), p + Vector2(4,-1), p + Vector2(3,2), p + Vector2(-2,2)])
		draw_colored_polygon(ore, Color(1.0, 0.73, 0.25, fade * 0.82))
	# Gold highlights pass through the two existing transparent pipe bends.
	for i in range(2):
		var t: float = fposmod(_elapsed / (3.8 + float(i) * 0.8) + float(i) * 0.35, 1.0)
		var fade: float = smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(0.9, 1.0, t))
		var path: PackedVector2Array = PIPE_A if i == 0 else PIPE_B
		var p: Vector2 = _point_on_path(path, t)
		draw_circle(p, 2.4, Color(1.0, 0.9, 0.47, 0.60 * fade))
	# Moving glints on the exposed gear teeth imply activity; the gear is baked.
	for i in range(2):
		var t: float = fposmod(_elapsed / 3.2 + float(i) * 0.5, 1.0)
		var p := Vector2(640.0 + sin(t * PI) * 20.0, 335.0 + t * 75.0)
		draw_circle(p, 2.0, Color(0.93, 0.75, 0.42, sin(t * PI) * 0.45))
