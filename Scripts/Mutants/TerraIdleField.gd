extends Node2D
## Idle-only ground rings and dust; the floor anchor is estimated.
var dimensions := Vector2(990, 755)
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
	draw_set_transform(Vector2(0, -h * .025), 0.0, Vector2(1.0, .18))
	for ring in range(3):
		var p: float = fposmod(phase + float(ring) / 3.0, 1.0)
		draw_arc(Vector2.ZERO, w * (.16 + p * .24), 0.0, TAU, 48, Color(.60, .52, .37, sin(p * PI) * .25), maxf(1.0, w * .0025), true)
	draw_set_transform(Vector2.ZERO)
	for i in range(10):
		var p: float = fposmod(phase + float(i) / 10.0, 1.0)
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var at := Vector2(side * w * (.20 + .09 * p) + sin(phase * TAU + float(i)) * w * .01, -h * (.04 + p * .12))
		draw_circle(at, w * (.0025 + float(i % 3) * .0008), Color(.70, .61, .43, sin(p * PI) * .3))
