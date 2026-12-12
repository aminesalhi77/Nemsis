extends Node2D
## Original idle-only spectral haze, sampled from the looping pose clock.
var dimensions := Vector2(980, 815)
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
	draw_set_transform(Vector2(0, -h * .02), 0.0, Vector2(1.0, .18))
	for ring in range(3):
		for seg in range(6):
			var angle: float = float(seg) * TAU / 6.0 + phase * TAU * (1.0 if ring % 2 == 0 else -1.0)
			draw_arc(Vector2.ZERO, w * (.26 + float(ring) * .11), angle, angle + .55, 12, Color(.48, .21, .75, pulse * .2), maxf(1.0, w * .0025), true)
	draw_set_transform(Vector2.ZERO)
	for i in range(12):
		var t: float = fposmod(phase + float(i) / 12.0, 1.0)
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var at := Vector2(side * w * (.24 + .2 * t) + sin(phase * TAU + i) * w * .012, -h * (.06 + t * .25))
		var alpha: float = sin(t * PI) * pulse
		draw_circle(at, w * (.002 + t * .004), Color(.44, .18, .69, alpha * .12))
		draw_circle(at, w * .0018, Color(.78, .57, .95, alpha * .38))
