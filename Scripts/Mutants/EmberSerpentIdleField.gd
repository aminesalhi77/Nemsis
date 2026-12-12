extends Node2D
## Original idle-only heat field sampled from the same looping idle clock.
var dimensions := Vector2(1225, 695)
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
	for i in range(18):
		var t: float = fposmod(phase + float(i) / 18.0, 1.0)
		var at := Vector2((float(i % 9) / 8.0 - .5) * w * .85 + sin(phase * TAU + i) * w * .014, -h * (.08 + t * .53))
		var alpha: float = sin(t * PI) * .38
		draw_circle(at, w * (.0018 + .001 * (1.0 - t)), Color(.86, .28, .06, alpha))
		draw_line(at, at + Vector2(0, h * .015), Color(.65, .16, .03, alpha * .6), maxf(1.0, w * .0012), true)
	# Low, broken amber heat arcs are behind the body, not gameplay hazards.
	draw_set_transform(Vector2(0, -h * .025), 0.0, Vector2(1.0, .18))
	for i in range(7):
		var angle: float = float(i) * TAU / 7.0 + phase * TAU
		draw_arc(Vector2.ZERO, w * .4, angle, angle + .48, 12, Color(.7, .23, .04, .21), maxf(1.0, w * .002), true)
	draw_set_transform(Vector2.ZERO)
