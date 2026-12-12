extends Node2D
## Idle-only shadow halo; floor anchor is estimated.
var dimensions := Vector2(1280, 740)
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
			draw_arc(Vector2.ZERO, w * (.16 + float(ring) * .07), angle, angle + .5, 12, Color(.55, .24, .8, pulse * .25), maxf(1.0, w * .002), true)
	draw_set_transform(Vector2.ZERO)
	for i in range(10):
		var p: float = fposmod(phase + float(i) / 10.0, 1.0)
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var at := Vector2(side * w * (.20 + .08 * p) + sin(phase * TAU + float(i)) * w * .01, -h * (.04 + p * .22))
		draw_circle(at, w * (.002 + float(i % 3) * .0007), Color(.65, .32, .9, sin(p * PI) * pulse * .45))
