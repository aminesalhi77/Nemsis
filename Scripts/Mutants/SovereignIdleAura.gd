extends Node2D
## Original idle-only crystal field, sampled from the rig clock. Drawn behind
## the armored silhouette; it does not move the actor or create gameplay effects.
var _phase: float = 0.0
var _dimensions := Vector2(813, 1098)

func setup(dimensions: Vector2) -> void:
	_dimensions = dimensions
	visible = false

func sample(animation_state: String, elapsed: float) -> void:
	visible = animation_state == "idle"
	if visible:
		_phase = fposmod(maxf(0.0, elapsed), 6.0) / 6.0
		queue_redraw()

func _draw() -> void:
	var h: float = _dimensions.y
	var w: float = _dimensions.x
	var pulse: float = 0.72 + 0.28 * sin(_phase * TAU)
	# A low and broad fractured-crystal halo grounds the character in the arena.
	draw_set_transform(Vector2(0, -h * 0.025), 0.0, Vector2(1.0, 0.23))
	for i in range(3):
		var radius: float = w * (0.35 + float(i) * 0.09)
		var offset: float = _phase * TAU * (1.0 if i % 2 == 0 else -1.0) + float(i)
		for segment in range(6):
			var a: float = offset + float(segment) * TAU / 6.0
			draw_arc(Vector2.ZERO, radius, a, a + 0.65, 12, Color(0.68, 0.51, 1.0, pulse * (0.45 - i * 0.09)), maxf(1.0, w * 0.004), true)
	draw_set_transform(Vector2.ZERO)
	# Orbiting translucent shards stay outside the face and sword's central line.
	for i in range(9):
		var angle: float = TAU * (_phase + float(i) / 9.0)
		var side: float = cos(angle)
		var point := Vector2(side * w * 0.49, -h * (0.22 + 0.24 * (0.5 + 0.5 * sin(angle))))
		var size: float = h * (0.009 + 0.006 * (0.5 + 0.5 * cos(angle)))
		var alpha: float = pulse * (0.2 + 0.25 * absf(side))
		var shape := PackedVector2Array([point + Vector2(0, -size * 2.2), point + Vector2(size * 0.65, 0), point + Vector2(0, size * 1.1), point - Vector2(size * 0.65, 0)])
		draw_colored_polygon(shape, Color(0.72, 0.66, 1.0, alpha))
		draw_line(shape[0], shape[2], Color(0.9, 0.86, 1.0, alpha * 0.85), maxf(1.0, w * 0.002), true)
