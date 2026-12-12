extends Node2D
## Original torso-anchored cosmetic, sampled from the hurt animation clock.
var _time: float = 0.0
var _strength: float = 0.0

func _ready() -> void:
	visible = false

func sample(animation_state: String, elapsed: float) -> void:
	_time = maxf(0.0, elapsed)
	_strength = 0.0
	if animation_state == "hurt":
		_strength = 1.0 - smoothstep(0.03, 0.35, _time)
	visible = _strength > 0.001
	if visible:
		queue_redraw()

func _draw() -> void:
	# A brief angular flash, followed by staggered violet crystal splinters.
	var flash: float = 1.0 - smoothstep(0.01, 0.12, _time)
	var cross := PackedVector2Array([Vector2(0, -46), Vector2(7, -7), Vector2(47, 0), Vector2(7, 7), Vector2(0, 46), Vector2(-7, 7), Vector2(-47, 0), Vector2(-7, -7)])
	draw_colored_polygon(cross, Color(0.91, 0.84, 1.0, flash * 0.60))
	for i in range(7):
		var delay: float = float(i % 3) * 0.025
		if _time < delay:
			continue
		var age: float = _time - delay
		var ray := Vector2.from_angle(float(i) * TAU / 7.0 + 0.2)
		var center: Vector2 = ray * (20.0 + age * (120.0 + 9.0 * float(i))) + Vector2(0.0, age * age * 110.0)
		var length: float = 5.0 + 3.0 * _strength
		var tangent: Vector2 = ray.orthogonal()
		var shape := PackedVector2Array([center - ray * length, center + tangent * 2.8, center + ray * length, center - tangent * 2.8])
		draw_colored_polygon(shape, Color(0.76, 0.63, 1.0, _strength * 0.7))
		draw_line(shape[0], shape[2], Color(0.95, 0.9, 1.0, _strength * 0.65), 1.5, true)
