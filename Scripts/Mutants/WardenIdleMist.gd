extends Node2D
## Original, idle-only forest haze sampled from the rig clock; no gameplay.
var _size := Vector2(1478, 1989)
var _phase: float = 0.0

func setup(dimensions: Vector2) -> void:
	_size = dimensions
	visible = false

func sample(animation_state: String, elapsed: float) -> void:
	visible = animation_state == "idle"
	if visible:
		_phase = fposmod(maxf(0.0, elapsed), 6.0) / 6.0
		queue_redraw()

func _draw() -> void:
	var w: float = _size.x
	var h: float = _size.y
	var pulse: float = 0.7 + 0.3 * sin(_phase * TAU)
	# Broad, broken earth-colored rings sit behind the boots.
	draw_set_transform(Vector2(0, -h * 0.018), 0.0, Vector2(1.0, 0.19))
	for ring in range(3):
		var radius: float = w * (0.28 + float(ring) * 0.11)
		for part in range(5):
			var angle: float = float(part) * TAU / 5.0 + _phase * TAU * (1.0 if ring % 2 == 0 else -1.0)
			draw_arc(Vector2.ZERO, radius, angle, angle + 0.7, 16, Color(0.65, 0.58, 0.43, pulse * 0.2), maxf(1.0, w * 0.003), true)
	draw_set_transform(Vector2.ZERO)
	# Small pale flecks circle the lower silhouette rather than cover his face.
	for i in range(10):
		var angle: float = TAU * (_phase + float(i) / 10.0)
		var point := Vector2(cos(angle) * w * 0.46, -h * (0.08 + 0.24 * (0.5 + 0.5 * sin(angle))))
		var radius: float = w * (0.002 + 0.002 * absf(cos(angle)))
		draw_circle(point, radius, Color(0.77, 0.72, 0.57, pulse * 0.32))
