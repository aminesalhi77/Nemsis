extends Node2D
## Original torso-anchored hit accent, sampled from the hurt clock only.
var _time: float = 0.0
var _strength: float = 0.0

func _ready() -> void:
	visible = false

func sample(animation_state: String, elapsed: float) -> void:
	_time = maxf(0.0, elapsed)
	_strength = 0.0
	if animation_state == "hurt":
		_strength = 1.0 - smoothstep(0.03, 0.36, _time)
	visible = _strength > 0.001
	if visible:
		queue_redraw()

func _draw() -> void:
	var flash: float = 1.0 - smoothstep(0.01, 0.12, _time)
	draw_arc(Vector2.ZERO, 35.0 + _time * 65.0, -1.9, 1.4, 24, Color(0.92, 0.79, 0.61, flash * 0.65), 3.0, true)
	for i in range(8):
		var delay: float = float(i % 3) * 0.025
		if _time < delay:
			continue
		var age: float = _time - delay
		var direction := Vector2.from_angle(float(i) * TAU / 8.0 + 0.25)
		var point: Vector2 = direction * (22.0 + age * (110.0 + float(i) * 7.0)) + Vector2(0, age * age * 100.0)
		var alpha: float = _strength * (1.0 - smoothstep(0.08, 0.32, age))
		draw_circle(point, 3.0 + 2.0 * alpha, Color(0.72, 0.64, 0.51, alpha * 0.6))
		draw_line(point - direction * 7.0, point + direction * 4.0, Color(0.92, 0.84, 0.69, alpha * 0.7), 2.0, true)
