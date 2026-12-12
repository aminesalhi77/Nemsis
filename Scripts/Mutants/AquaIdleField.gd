extends Node2D
## Idle-only sampled ripples around an estimated actor floor anchor.
var dimensions := Vector2(890, 940)
var phase: float = 0.0
func setup(size: Vector2) -> void:
	dimensions = size
	visible = false
func sample(animation_state: String, elapsed: float) -> void:
	visible = animation_state == "idle"
	if visible:
		phase = fposmod(maxf(elapsed, 0.0), 6.0) / 6.0
		queue_redraw()
func _draw() -> void:
	var w: float = dimensions.x
	var h: float = dimensions.y
	draw_set_transform(Vector2(0, -h * .025), 0.0, Vector2(1.0, .18))
	for i in range(3):
		var p: float = fposmod(phase + float(i) / 3.0, 1.0)
		var alpha: float = sin(p * PI) * .28
		draw_arc(Vector2.ZERO, w * (.16 + p * .27), 0.0, TAU, 48, Color(.34, .85, .95, alpha), maxf(1.0, w * .003), true)
	draw_set_transform(Vector2.ZERO)
	for i in range(9):
		var p: float = fposmod(phase + float(i) / 9.0, 1.0)
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var at := Vector2(side * w * (.20 + .08 * p) + sin(phase * TAU + float(i)) * w * .012, -h * (.04 + p * .23))
		var radius: float = w * (.003 + float(i % 3) * .001)
		draw_arc(at, radius, 0.0, TAU, 12, Color(.65, .96, 1.0, sin(p * PI) * .48), maxf(1.0, w * .0015), true)
