extends Node2D
## Level 3 mining activity in original 1408x768 texture coordinates.
const DRILL: Texture2D = preload("res://Assets/Buildings/GoldMineSpace/Effects/Level03_Drill.png")
const DRILL_PIVOT := Vector2(355, 488)
const DRILL_OFFSET := Vector2(-44, -12)
const BEACONS: Array[Rect2] = [Rect2(423, 198, 18, 23), Rect2(687, 60, 18, 23)]
var _elapsed := 0.0
var _redraw_elapsed := 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	visible = _building.current_level == 3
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
	# A limited 2D rocking and vibration of the isolated spiral: not axial spin.
	var angle: float = 0.0 if _building.is_ghost else sin(_elapsed * TAU / 2.1) * deg_to_rad(1.8)
	var vibration: float = 0.0 if _building.is_ghost else sin(_elapsed * TAU / 0.5) * 0.55
	draw_set_transform(DRILL_PIVOT + Vector2(0, vibration), angle, Vector2.ONE)
	draw_texture(DRILL, DRILL_OFFSET)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _building.is_ghost:
		return
	# Two independently timed roof beacons; retain each lamp's casing.
	for i in range(BEACONS.size()):
		var wave: float = sin(_elapsed * TAU / (6.4 + float(i) * 1.3) + float(i) * PI)
		draw_rect(BEACONS[i], Color(0.02, 0.12, 0.14, smoothstep(-0.3, 0.45, wave) * 0.68))
	# Additional ore advances along the existing short conveyor. The original
	# nuggets are baked into the source and remain stationary beneath it.
	for i in range(3):
		var t: float = fposmod(_elapsed / 4.0 + float(i) / 3.0, 1.0)
		var fade: float = smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.82, 1.0, t))
		var pos := Vector2(612.0 + 123.0 * t, 474.0 + 61.0 * t)
		var ore := PackedVector2Array([pos + Vector2(-4,-2), pos + Vector2(1,-5), pos + Vector2(5,-2), pos + Vector2(4,2), pos + Vector2(-2,3)])
		draw_colored_polygon(ore, Color(1.0, 0.74, 0.27, fade * 0.8))
	# Dust at the ground-contact point, not an invented exhaust stack.
	for i in range(3):
		var t: float = fposmod(_elapsed / 4.8 + float(i) / 3.0, 1.0)
		var p := Vector2(339.0 - 18.0 * t + sin(t * 4.0 + float(i)) * 3.0, 579.0 - t * 18.0)
		draw_circle(p, 3.0 + 6.0 * t, Color(0.68, 0.62, 0.50, sin(t * PI) * 0.13))
