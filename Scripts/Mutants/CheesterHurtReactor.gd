extends Node2D
## Presentation-only response anchored to the reactor. Every shape is sampled
## from the hurt clip's clock, so interruption and time scaling stay coherent.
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
	# A sharp initial power dip and a smaller recovery pulse; no random timers.
	var dip: float = 1.0 - 0.45 * exp(-pow((_time - 0.09) / 0.045, 2.0))
	var flicker: float = (0.70 + 0.30 * absf(sin(_time * 25.0))) * _strength * dip
	for i in range(4, 0, -1):
		draw_circle(Vector2.ZERO, float(i) * 16.0, Color(0.25, 0.9, 1.0, flicker * 0.025))
	# A short partial arc breaks up the flash and never obscures the whole body.
	draw_arc(Vector2.ZERO, 45.0 + _time * 48.0, -1.55, 1.2, 24, Color(0.65, 1.0, 1.0, flicker * 0.45), 2.5, true)
	# Sparks start at different points around the metal rim and trail outwards.
	for i in range(6):
		var delay: float = float(i % 3) * 0.025
		var age: float = maxf(0.0, _time - delay)
		if _time < delay:
			continue
		var direction := Vector2.from_angle(float(i) * TAU / 6.0 + 0.3)
		var point: Vector2 = direction * (45.0 + age * (105.0 + float(i) * 8.0)) + Vector2(0.0, age * age * 120.0)
		var alpha: float = (1.0 - smoothstep(0.08, 0.33, age)) * _strength
		draw_line(point - direction * (5.0 + alpha * 6.0), point, Color(0.83, 0.99, 1.0, alpha * 0.8), 2.5, true)
