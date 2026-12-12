extends Node2D
## Original ground-only idle field; sampled by the rig clock, no gameplay.
var _size := Vector2(825, 1035)
var _phase: float = 0.0

func setup(dimensions: Vector2) -> void:
	_size = dimensions
	visible = false

func sample(animation_state: String, elapsed: float) -> void:
	visible = animation_state == "idle"
	if visible:
		_phase = fposmod(maxf(0.0, elapsed), 12.0) / 12.0
		queue_redraw()

func _draw() -> void:
	var w: float = _size.x
	var h: float = _size.y
	var pulse: float = 0.65 + 0.35 * sin(_phase * TAU * 2.0)
	draw_set_transform(Vector2(0, -h * 0.02), 0.0, Vector2(1.0, 0.21))
	for ring in range(3):
		var radius: float = w * (0.29 + float(ring) * 0.12)
		for seg in range(6):
			var angle: float = float(seg) * TAU / 6.0 + _phase * TAU * (1.0 if ring % 2 == 0 else -1.0)
			draw_arc(Vector2.ZERO, radius, angle, angle + 0.6, 14, Color(0.56, 0.91, 0.20, pulse * 0.22), maxf(1.0, w * 0.003), true)
	draw_set_transform(Vector2.ZERO)
	for i in range(8):
		var phase: float = fposmod(_phase * 2.0 + float(i) / 8.0, 1.0)
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var point := Vector2(side * w * (0.29 + phase * 0.16), -h * (0.05 + phase * 0.20))
		var alpha: float = sin(phase * PI) * pulse * 0.32
		draw_line(point, point + Vector2(0, -h * 0.008), Color(0.72, 1.0, 0.37, alpha), maxf(1.0, w * 0.002), true)
