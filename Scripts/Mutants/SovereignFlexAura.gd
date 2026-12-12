extends Node2D
## Original non-gameplay challenge effect sampled on the rig animation clock.
var _size := Vector2(813, 1098)
var _time: float = 0.0
var _strength: float = 0.0

func setup(dimensions: Vector2) -> void:
	_size = dimensions
	visible = false

func sample(animation_state: String, clip: String, elapsed: float) -> void:
	_time = elapsed
	_strength = 0.0
	if animation_state == "flex" and clip == "flex":
		_strength = smoothstep(0.45, 1.12, elapsed) * (1.0 - smoothstep(1.85, 2.75, elapsed))
	visible = _strength > 0.001
	if visible:
		queue_redraw()

func _draw() -> void:
	var w: float = _size.x
	var h: float = _size.y
	# Crown behind the head and shoulders, opening as the blade is raised.
	var center := Vector2(-w * 0.02, -h * 0.74)
	var lift: float = smoothstep(0.45, 1.2, _time)
	for i in range(7):
		var x: float = float(i - 3) * w * 0.095
		var height: float = h * (0.10 + 0.13 * (1.0 - absf(float(i - 3)) / 3.0)) * lift
		var foot := center + Vector2(x, h * 0.025)
		var points := PackedVector2Array([foot + Vector2(-w * 0.035, 0), foot + Vector2(0, -height), foot + Vector2(w * 0.035, 0)])
		draw_colored_polygon(points, Color(0.66, 0.47, 1.0, _strength * 0.30))
		draw_polyline(PackedVector2Array([points[0], points[1], points[2]]), Color(0.88, 0.78, 1.0, _strength * 0.8), maxf(2.0, w * 0.004), true)
	# Broken elliptical circles flare across the arena floor without affecting play.
	draw_set_transform(Vector2(0, -h * 0.02), 0.0, Vector2(1.0, 0.22))
	for ring in range(3):
		var radius: float = w * (0.34 + ring * 0.15 + lift * 0.08)
		for seg in range(8):
			var angle: float = float(seg) * TAU / 8.0 + _time * (0.45 if ring % 2 == 0 else -0.45)
			draw_arc(Vector2.ZERO, radius, angle, angle + 0.5, 12, Color(0.76, 0.63, 1.0, _strength * 0.55), maxf(2.0, w * 0.004), true)
	draw_set_transform(Vector2.ZERO)
