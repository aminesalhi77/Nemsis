extends Node2D
## Visual-only level 2 machinery in 1408x768 texture coordinates.
const DRILL: Texture2D = preload("res://Assets/Buildings/GoldMineSpace/Effects/Level02_Drill.png")
const DRILL_PIVOT := Vector2(338, 465)
const DRILL_OFFSET := Vector2(-59, -14)
const INDICATORS: Array[Rect2] = [
	Rect2(436, 377, 11, 6), Rect2(492, 351, 9, 6),
	Rect2(575, 394, 8, 8), Rect2(590, 400, 8, 8),
	Rect2(922, 373, 24, 9),
]
var _elapsed := 0.0
var _redraw_elapsed := 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	# Render the detached drill even on a move/placement ghost, but keep it still.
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
	if _redraw_elapsed >= 0.066:
		_redraw_elapsed = fmod(_redraw_elapsed, 0.066)
		queue_redraw()

func _draw() -> void:
	if not _building:
		return
	# The split screw rocks subtly; this is 2D motion, not true axial rotation.
	var rocking: float = 0.0 if _building.is_ghost else sin(_elapsed * TAU / 1.8) * deg_to_rad(2.0)
	var vibration: float = 0.0 if _building.is_ghost else sin(_elapsed * TAU / 0.45) * 0.6
	draw_set_transform(DRILL_PIVOT + Vector2(0, vibration), rocking, Vector2.ONE)
	draw_texture(DRILL, DRILL_OFFSET)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _building.is_ghost:
		return
	for i in range(INDICATORS.size()):
		var wave: float = sin(_elapsed * TAU / (6.0 + float(i) * 1.2) + float(i) * 1.7)
		draw_rect(INDICATORS[i], Color(0.02, 0.12, 0.14, smoothstep(-0.35, 0.45, wave) * 0.7))
	# Belt guide lines and small ore chunks travel from the opening to the bin;
	# the nuggets already painted on the source art cannot be removed exactly.
	for i in range(3):
		var t: float = fposmod(_elapsed / 3.0 + float(i) / 3.0, 1.0)
		var fade: float = smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.80, 1.0, t))
		var pos := Vector2(451.0 + 47.0 * t, 438.0 + 31.0 * t)
		draw_line(pos + Vector2(-4, 4), pos + Vector2(4, 1), Color(0.72, 0.72, 0.64, fade * 0.38), 1.5, true)
		var ore := PackedVector2Array([pos + Vector2(-4,-2), pos + Vector2(1,-5), pos + Vector2(5,-2), pos + Vector2(4,2), pos + Vector2(-2,3)])
		draw_colored_polygon(ore, Color(1.0, 0.72, 0.23, fade * 0.85))
	# Gentle exhaust rises from the actual stack; dust emerges near the drill.
	for i in range(4):
		var t: float = fposmod(_elapsed / 6.0 + float(i) / 4.0, 1.0)
		var fade: float = sin(t * PI) * 0.14
		var p := Vector2(822.0 + sin(t * 4.0 + float(i)) * 10.0, 43.0 - 60.0 * t)
		draw_circle(p, 3.0 + 10.0 * t, Color(0.68, 0.69, 0.67, fade))
	for i in range(2):
		var t: float = fposmod(_elapsed / 3.8 + float(i) * 0.5, 1.0)
		var p := Vector2(310.0 - 15.0 * t, 550.0 - 18.0 * t)
		draw_circle(p, 3.0 + 6.0 * t, Color(0.68, 0.62, 0.50, sin(t * PI) * 0.12))
