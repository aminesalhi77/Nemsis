extends Node2D
## Idle-only pressure ripples and bubbles; floor position is an estimate.
var dimensions := Vector2(700, 660)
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
	var pulse: float = .7 + .3 * sin(phase * TAU)
	draw_set_transform(Vector2(0, -h * .025), 0.0, Vector2(1.0, .18))
	for ring in range(3):
		var radius: float = w * (.20 + float(ring) * .10)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(.23, .79, .87, pulse * (.22 - float(ring) * .04)), maxf(1.0, w * .0025), true)
	draw_set_transform(Vector2.ZERO)
	for i in range(12):
		var t: float = fposmod(phase + float(i) / 12.0, 1.0)
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var at := Vector2(side * w * (.25 + .11 * t) + sin(phase * TAU + i) * w * .012, -h * (.04 + t * .25))
		var alpha: float = sin(t * PI) * pulse
		draw_arc(at, w * (.003 + t * .006), 0.0, TAU, 16, Color(.56, .95, 1.0, alpha * .45), maxf(1.0, w * .0018), true)
