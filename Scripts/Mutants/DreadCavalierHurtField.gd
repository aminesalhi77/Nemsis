extends Node2D
## Cosmetic hurt-only ripple behind the mounted body; anchor is an estimate.
var dimensions := Vector2(980, 815)
var elapsed: float = 0.0
func setup(size: Vector2) -> void:
	dimensions = size
	visible = false
func sample(animation_state: String, at: float) -> void:
	visible = animation_state == "hurt"
	elapsed = at
	queue_redraw()
func _draw() -> void:
	var fade: float = 1.0 - smoothstep(.05, .75, elapsed)
	if fade <= 0.0:
		return
	var center := Vector2(dimensions.x * .09, -dimensions.y * .43)
	for ring in range(3):
		var radius: float = dimensions.x * (.08 + elapsed * (.14 + float(ring) * .035))
		draw_arc(center, radius, 0.0, TAU, 40, Color(.68, .38, .95, fade * .32), maxf(1.0, dimensions.x * .0025), true)
	for i in range(14):
		var ray := Vector2.from_angle(float(i) * TAU / 14.0)
		var at: Vector2 = center + ray * dimensions.x * (.07 + elapsed * (.13 + float(i % 3) * .025))
		draw_line(at, at + ray * dimensions.x * .012, Color(.83, .65, 1.0, fade * .65), maxf(1.0, dimensions.x * .002), true)
