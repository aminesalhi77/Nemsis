extends Node2D
## Personality-only cinder, positioned at the approximately mapped snout.
var elapsed: float = 0.0
func sample(animation_state: String, at: float) -> void:
	visible = animation_state == "flex"
	elapsed = at
	queue_redraw()
func _draw() -> void:
	var alpha: float = smoothstep(.8, 1.15, elapsed) * (1.0 - smoothstep(3.3, 3.9, elapsed))
	if alpha <= 0.0:
		return
	var age: float = maxf(0.0, elapsed - .8)
	var point := Vector2(16.0 + sin(age * 1.8) * 16.0, -age * 24.0)
	for i in range(3, 0, -1):
		draw_circle(point, 6.0 + float(i) * 7.0, Color(.72, .20, .035, alpha * .07))
	draw_circle(point, 5.0, Color(.96, .38, .08, alpha * .9))
	for i in range(6):
		var at: Vector2 = point + Vector2(sin(elapsed * 3.0 + i * 2.1) * (10.0 + i * 3.0), -float(i) * 8.0)
		draw_line(at, at + Vector2(0, 5.0), Color(.8, .25, .04, alpha * .48), 1.5, true)
