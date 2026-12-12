extends Node2D
## Cosmetic hit flicker sampled from the hurt clock, anchored to the reactor.
var _time: float = 0.0
var _strength: float = 0.0

func sample(animation_state: String, elapsed: float) -> void:
	_time = maxf(0.0, elapsed)
	_strength = 0.0
	if animation_state == "hurt":
		_strength = 1.0 - smoothstep(0.04, 0.42, _time)
	visible = _strength > 0.001
	if visible:
		queue_redraw()

func _draw() -> void:
	var flicker: float = (0.65 + 0.35 * absf(sin(_time * 29.0))) * _strength
	for i in range(4, 0, -1):
		draw_circle(Vector2.ZERO, float(i) * 17.0, Color(0.25, 0.9, 1.0, flicker * 0.025))
	draw_arc(Vector2.ZERO, 47.0 + _time * 55.0, -1.7, 1.5, 24, Color(0.65, 1.0, 1.0, flicker * 0.5), 3.0, true)
	for i in range(6):
		var direction := Vector2.from_angle(float(i) * TAU / 6.0 + 0.3)
		var point: Vector2 = direction * (47.0 + _time * (110.0 + float(i) * 8.0))
		draw_line(point - direction * 9.0, point, Color(0.83, 0.99, 1.0, flicker * 0.8), 2.5, true)
