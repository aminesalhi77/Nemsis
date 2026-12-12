extends Node2D
## Procedural engine flame, local origin at the ship's rear. Faces left.
## No image, gameplay nodes, collision, or input are involved.

@export_range(1.0, 60.0, 1.0) var refresh_fps: float = 24.0
var _elapsed: float = 0.0
var _redraw_elapsed: float = 0.0

func _process(delta: float) -> void:
	_elapsed += delta
	_redraw_elapsed += delta
	var interval: float = 1.0 / maxf(1.0, refresh_fps)
	if _redraw_elapsed >= interval:
		_redraw_elapsed = fmod(_redraw_elapsed, interval)
		queue_redraw()

func _draw() -> void:
	var flicker: float = 0.84 + 0.11 * sin(_elapsed * 19.0) + 0.05 * sin(_elapsed * 31.0)
	var sway: float = sin(_elapsed * 8.0) * 1.8
	draw_colored_polygon(PackedVector2Array([
		Vector2(2, -7), Vector2(-14, -8), Vector2(-47 * flicker, sway),
		Vector2(-14, 8), Vector2(2, 7)
	]), Color(0.48, 0.28, 1.0, 0.32))
	draw_colored_polygon(PackedVector2Array([
		Vector2(2, -4), Vector2(-10, -4), Vector2(-32 * flicker, sway * 0.55),
		Vector2(-10, 4), Vector2(2, 4)
	]), Color(0.45, 0.8, 1.0, 0.78))
	draw_colored_polygon(PackedVector2Array([
		Vector2(2, -2), Vector2(-9, -2), Vector2(-19 * flicker, 0),
		Vector2(-9, 2), Vector2(2, 2)
	]), Color(0.95, 0.97, 1.0, 0.95))
