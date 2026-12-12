extends Node2D
## Idle-only grave ring and motes; floor position is an estimate.
var dimensions := Vector2(850, 950)
var phase: float = 0.0
func setup(size: Vector2) -> void:
	dimensions = size
	visible = false
func sample(animation_state: String, elapsed: float) -> void:
	visible = animation_state == "idle"
	if visible:
		phase = fposmod(maxf(elapsed, 0.0), 7.0) / 7.0
		queue_redraw()
func _draw() -> void:
	var w: float = dimensions.x
	var h: float = dimensions.y
	var pulse: float = .7 + .3 * sin(phase * TAU)
	draw_set_transform(Vector2(0, -h * .025), 0.0, Vector2(1.0, .18))
	for ring in range(3):
		for segment in range(7):
			var angle: float = float(segment) * TAU / 7.0 + phase * TAU * (1.0 if ring % 2 == 0 else -1.0)
			draw_arc(Vector2.ZERO, w * (.22 + float(ring) * .10), angle, angle + .55, 12, Color(.51, .22, .66, pulse * .22), maxf(1.0, w * .0025), true)
	draw_set_transform(Vector2.ZERO)
	for i in range(12):
		var t: float = fposmod(phase + float(i) / 12.0, 1.0)
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var at := Vector2(side * w * (.25 + .12 * t) + sin(phase * TAU + i) * w * .015, -h * (.04 + t * .22))
		var alpha: float = sin(t * PI) * pulse
		draw_circle(at, w * (.003 + t * .004), Color(.38, .13, .52, alpha * .18))
		draw_circle(at, w * .0018, Color(.78, .52, .91, alpha * .42))
