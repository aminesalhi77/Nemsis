extends Node2D
## Idle-only diagnostic floor ring; anchor is estimated.
var dimensions := Vector2(740, 730)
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
	var pulse: float = .65 + .35 * sin(phase * TAU)
	draw_set_transform(Vector2(0, -h * .025), 0.0, Vector2(1.0, .18))
	for ring in range(3):
		for segment in range(8):
			var angle: float = float(segment) * TAU / 8.0 + phase * TAU * (1.0 if ring % 2 == 0 else -1.0)
			draw_arc(Vector2.ZERO, w * (.18 + float(ring) * .08), angle, angle + .45, 12, Color(.25, .84, 1.0, pulse * .25), maxf(1.0, w * .0025), true)
	draw_set_transform(Vector2.ZERO)
	for i in range(10):
		var p: float = fposmod(phase + float(i) / 10.0, 1.0)
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var at := Vector2(side * w * (.21 + .08 * p), -h * (.04 + p * .15))
		draw_line(at + Vector2(-w * .004, 0), at + Vector2(w * .004, 0), Color(.53, .95, 1.0, sin(p * PI) * pulse * .45), maxf(1.0, w * .002), true)
