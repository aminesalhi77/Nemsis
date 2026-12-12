extends Node2D
## Idle-only prismatic ground glints; the floor anchor is an estimate.
var dimensions := Vector2(600, 720)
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
		for segment in range(8):
			var angle: float = float(segment) * TAU / 8.0 + phase * TAU * (1.0 if ring % 2 == 0 else -1.0)
			var color := Color.from_hsv(fposmod(float(segment) / 8.0 + phase, 1.0), .65, 1.0, pulse * .25)
			draw_arc(Vector2.ZERO, w * (.23 + float(ring) * .10), angle, angle + .44, 12, color, maxf(1.0, w * .003), true)
	draw_set_transform(Vector2.ZERO)
	for i in range(12):
		var t: float = fposmod(phase + float(i) / 12.0, 1.0)
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var at := Vector2(side * w * (.25 + .12 * t) + sin(phase * TAU + i) * w * .012, -h * (.04 + t * .20))
		var color := Color.from_hsv(fposmod(float(i) / 12.0 + phase, 1.0), .6, 1.0, sin(t * PI) * pulse * .5)
		draw_line(at + Vector2(-w * .006, 0), at + Vector2(w * .006, 0), color, maxf(1.0, w * .002), true)
		draw_line(at + Vector2(0, -h * .006), at + Vector2(0, h * .006), color, maxf(1.0, w * .002), true)
