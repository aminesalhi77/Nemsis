extends Node2D
## Original non-gameplay personality field, sampled from the rig clock.
var _size := Vector2(1478, 1989)
var _time: float = 0.0
var _strength: float = 0.0

func setup(dimensions: Vector2) -> void:
	_size = dimensions
	visible = false

func sample(animation_state: String, elapsed: float) -> void:
	_time = maxf(0.0, elapsed)
	_strength = 0.0
	if animation_state == "flex":
		_strength = smoothstep(0.35, 1.0, _time) * (1.0 - smoothstep(1.55, 2.55, _time))
	visible = _strength > 0.001
	if visible:
		queue_redraw()

func _draw() -> void:
	var w: float = _size.x
	var h: float = _size.y
	# Broad earthen sigils below; colored arcs behind the silhouette.
	draw_set_transform(Vector2(0, -h * 0.02), 0.0, Vector2(1.0, 0.20))
	for ring in range(3):
		var radius: float = w * (0.30 + float(ring) * 0.13)
		for seg in range(7):
			var angle: float = float(seg) * TAU / 7.0 + _time * (0.5 if ring % 2 == 0 else -0.5)
			draw_arc(Vector2.ZERO, radius, angle, angle + 0.55, 16, Color(0.76, 0.67, 0.49, _strength * 0.5), maxf(2.0, w * 0.003), true)
	draw_set_transform(Vector2.ZERO)
	# Ghostly arcs frame the upper silhouette, without covering face or weapon.
	var center := Vector2(0, -h * 0.58)
	for side in [-1, 1]:
		var angle: float = 0.0 if side > 0 else PI
		draw_arc(center, w * 0.44, angle - 0.55, angle + 0.55, 24, Color(0.75, 0.83, 0.75, _strength * 0.36), maxf(2.0, w * 0.003), true)
	for i in range(12):
		var phase: float = fposmod(_time * 0.55 + float(i) / 12.0, 1.0)
		var angle: float = float(i) * TAU / 12.0
		var point := Vector2(cos(angle) * w * (0.34 + phase * 0.18), -h * (0.12 + phase * 0.55))
		var alpha: float = _strength * sin(PI * phase) * 0.55
		draw_circle(point, maxf(2.0, w * 0.003), Color(0.88, 0.87, 0.72, alpha))
