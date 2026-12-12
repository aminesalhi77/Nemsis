extends Node2D
## Throne Vigil: original looping idle-only spectral floor and wisps.
var dimensions := Vector2(840, 919)
var phase: float = 0.0
func setup(size: Vector2) -> void:
	dimensions = size
	visible = false
func sample(animation_state: String, elapsed: float) -> void:
	visible = animation_state == "idle"
	if visible:
		phase = fposmod(maxf(elapsed, 0.0), 8.0) / 8.0
		queue_redraw()
func _draw() -> void:
	var w: float = dimensions.x
	var h: float = dimensions.y
	var pulse: float = .7 + .3 * sin(phase * TAU)
	draw_set_transform(Vector2(0, -h * .025), 0.0, Vector2(1.0, .18))
	for ring in range(3):
		for segment in range(8):
			var angle: float = float(segment) * TAU / 8.0 + phase * TAU * (1.0 if ring % 2 == 0 else -1.0)
			draw_arc(Vector2.ZERO, w * (.23 + float(ring) * .095), angle, angle + .42, 12, Color(.59, .24, .78, pulse * .23), maxf(1.0, w * .0025), true)
	draw_set_transform(Vector2.ZERO)
	for i in range(12):
		var t: float = fposmod(phase + float(i) / 12.0, 1.0)
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var at := Vector2(side * w * (.29 + .08 * t) + sin(phase * TAU + i) * w * .015, -h * (.045 + t * .22))
		var alpha: float = sin(t * PI) * pulse
		draw_circle(at, w * (.002 + t * .004), Color(.5, .2, .75, alpha * .15))
		draw_circle(at, w * .002, Color(.84, .59, 1.0, alpha * .45))
