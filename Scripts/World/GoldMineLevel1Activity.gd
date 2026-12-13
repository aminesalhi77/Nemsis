extends Node2D
## Visual-only level 1 machinery, source texture coordinates 1408x768.
## The obscured wheel is suggested by travelling highlights on its visible rim;
## the large drill body remains part of the static artwork.
var _elapsed := 0.0
var _redraw_elapsed := 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	visible = _building.current_level == 1 and not _building.is_ghost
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

func _draw() -> void:
	if not _building or _building.is_ghost:
		return
	# Door lamp: independently dim the glass, leaving its cage untouched.
	var lamp_wave: float = sin(_elapsed * TAU / 8.2)
	var dim: float = smoothstep(-0.45, 0.35, lamp_wave)
	draw_colored_polygon(PackedVector2Array([Vector2(589, 416), Vector2(598, 408), Vector2(608, 415), Vector2(608, 449), Vector2(599, 460), Vector2(589, 451)]), Color(0.015, 0.11, 0.13, dim * 0.72))
	# Highlights travel along the exposed upper-left teeth of the partially
	# occluded drive wheel. The original housing and drill remain fixed.
	for i in range(9):
		var angle: float = fposmod(_elapsed * 0.9 + i * TAU / 9.0, TAU)
		var c: float = cos(angle)
		var s: float = sin(angle)
		if c < -0.3 and s < 0.65:
			var outer := Vector2(978.0 + c * 52.0, 359.0 + s * 49.0)
			var inner := Vector2(978.0 + c * 45.0, 359.0 + s * 43.0)
			draw_line(inner, outer, Color(0.84, 0.78, 0.61, 0.45), 3.0, true)
	# Tiny irregular gold pieces descend the real chute, disappearing into ore.
	for i in range(2):
		var t: float = fposmod(_elapsed / 2.3 + float(i) * 0.5, 1.0)
		var p := Vector2(805.0 + 47.0 * t, 438.0 + 57.0 * t)
		var alpha: float = smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.82, 1.0, t))
		var nugget := PackedVector2Array([p + Vector2(-4, -3), p + Vector2(2, -5), p + Vector2(5, 0), p + Vector2(1, 4), p + Vector2(-4, 2)])
		draw_colored_polygon(nugget, Color(1.0, 0.72, 0.22, 0.9 * alpha))
	# Sparse dust drifts upward near the working machinery, not a smoke stack.
	for i in range(3):
		var t: float = fposmod(_elapsed / 5.5 + float(i) / 3.0, 1.0)
		var fade: float = sin(t * PI) * 0.15
		var p := Vector2(1060.0 + sin(t * 5.0 + float(i)) * 8.0, 205.0 - t * 50.0)
		draw_circle(p, 4.0 + t * 10.0, Color(0.64, 0.62, 0.55, fade))
