extends Node2D
## Hurt-only sparks at the estimated surface-mapped head anchor.
var elapsed: float = 0.0
func sample(animation_state: String, at: float) -> void:
	visible = animation_state == "hurt"
	elapsed = at
	queue_redraw()
func _draw() -> void:
	var fade: float = 1.0 - smoothstep(.05, .65, elapsed)
	if fade <= 0.0:
		return
	draw_arc(Vector2.ZERO, 8.0 + elapsed * 65.0, 0.0, TAU, 32, Color(.86, .29, .06, fade * .55), 2.0, true)
	for i in range(12):
		var ray := Vector2.from_angle(float(i) * TAU / 12.0)
		var at: Vector2 = ray * (12.0 + elapsed * (65.0 + float(i % 3) * 16.0))
		draw_line(at, at + ray * 8.0, Color(.95, .4, .1, fade * .8), 2.0, true)
