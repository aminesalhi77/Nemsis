extends Node2D
## Level 5 extraction ring, drill, belt and chambers in source-image pixels.
const DRILL: Texture2D = preload("res://Assets/Buildings/GoldMineSpace/Effects/Level05_Drill.png")
const DRILL_PIVOT := Vector2(677, 426)
const DRILL_OFFSET := Vector2(-42, -9)
const CHAMBERS: Array[Rect2] = [Rect2(895, 546, 24, 33), Rect2(1020, 469, 23, 30)]
var _elapsed := 0.0
var _redraw_elapsed := 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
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
	if _redraw_elapsed >= 0.066:
		_redraw_elapsed = fmod(_redraw_elapsed, 0.066)
		queue_redraw()

func _draw() -> void:
	if not _building:
		return
	# Limited 2D rocking, not true axial spin; the ring/housing remain fixed.
	var angle: float = 0.0 if _building.is_ghost else sin(_elapsed * TAU / 2.2) * deg_to_rad(1.6)
	var vibration: float = 0.0 if _building.is_ghost else sin(_elapsed * TAU / 0.5) * 0.5
	draw_set_transform(DRILL_PIVOT + Vector2(0, vibration), angle, Vector2.ONE)
	draw_texture(DRILL, DRILL_OFFSET)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _building.is_ghost:
		return
	for i in range(CHAMBERS.size()):
		var wave: float = 0.5 + 0.5 * sin(_elapsed * TAU / (5.5 + float(i) * 1.5) + float(i) * 1.9)
		draw_rect(CHAMBERS[i], Color(0.025, 0.18, 0.20, 0.06 + wave * 0.19))
	# A pair of highlights moves around the visible front of the extraction
	# ring. It is an energy-light effect; the baked metal ring does not rotate.
	for i in range(2):
		var a: float = fposmod(_elapsed * TAU / 7.0 + float(i) * PI, TAU)
		if sin(a) > 0.35:
			var p := Vector2(677.0 + cos(a) * 109.0, 315.0 + sin(a) * 49.0)
			draw_circle(p, 3.8, Color(0.40, 1.0, 1.0, 0.62))
	# Extra gold travels along the painted conveyor; original nuggets remain.
	for i in range(3):
		var t: float = fposmod(_elapsed / 3.8 + float(i) / 3.0, 1.0)
		var fade: float = smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.82, 1.0, t))
		var p := Vector2(732.0 + 112.0 * t, 550.0 + 45.0 * t)
		var ore := PackedVector2Array([p + Vector2(-4,-2), p + Vector2(1,-5), p + Vector2(5,-2), p + Vector2(4,2), p + Vector2(-2,3)])
		draw_colored_polygon(ore, Color(1.0, 0.74, 0.27, fade * 0.8))
	# Fine dust at the drill's contact with gold-bearing material.
	for i in range(2):
		var t: float = fposmod(_elapsed / 4.5 + float(i) * 0.5, 1.0)
		var p := Vector2(665.0 - 12.0 * t, 488.0 - 14.0 * t)
		draw_circle(p, 2.5 + 5.0 * t, Color(0.70, 0.63, 0.48, sin(t * PI) * 0.11))
