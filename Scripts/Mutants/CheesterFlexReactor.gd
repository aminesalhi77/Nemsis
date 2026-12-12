extends Node2D
## One sampled, non-gameplay effect attached to either core or raised gauntlet.
var is_gauntlet: bool = false
var _time: float = 0.0
var _strength: float = 0.0

func sample(animation_state: String, elapsed: float) -> void:
	_time = elapsed
	_strength = 0.0
	if animation_state == "flex":
		_strength = smoothstep(0.55, 1.0, elapsed) * (1.0 - smoothstep(1.85, 2.35, elapsed))
	visible = _strength > 0.001
	if visible:
		queue_redraw()

func _draw() -> void:
	var radius: float = 75.0 if is_gauntlet else 58.0
	var pulse: float = (0.7 + 0.3 * sin(_time * 9.0)) * _strength
	for i in range(4, 0, -1):
		draw_circle(Vector2.ZERO, radius * float(i) / 4.0, Color(0.1, 0.9, 1.0, pulse * 0.025))
	draw_arc(Vector2.ZERO, radius, -_time * 2.0, -_time * 2.0 + PI * 1.35, 32, Color(0.35, 1.0, 1.0, pulse * 0.55), 4.0, true)
	for i in range(7):
		var phase: float = fposmod(_time * 0.8 + float(i) / 7.0, 1.0)
		var direction := Vector2.from_angle(float(i) * TAU / 7.0 + _time * 0.5)
		var point: Vector2 = direction * (radius * 0.65 + phase * radius * 0.8)
		draw_circle(point, 3.5 * (1.0 - phase * 0.5), Color(0.7, 1.0, 1.0, sin(phase * PI) * pulse * 0.8))
