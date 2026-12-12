extends Node2D
## Cosmetic hurt-only grave ripple behind the body; anchor is estimated.
var dimensions := Vector2(850, 950)
var elapsed: float = 0.0
func setup(size: Vector2) -> void:
	dimensions = size
	visible = false
func sample(animation_state: String, at: float) -> void:
	visible = animation_state == "hurt"
	elapsed = at
	queue_redraw()
func _draw() -> void:
	var fade: float = 1.0 - smoothstep(.05, .7, elapsed)
	if fade <= 0.0:
		return
	var center := Vector2(0, -dimensions.y * .55)
	for ring in range(3):
		var radius: float = dimensions.x * (.09 + elapsed * (.17 + float(ring) * .04))
		for segment in range(6):
			var angle: float = float(segment) * TAU / 6.0 + elapsed * .5
			var color := Color(.64, .32, .82, fade * .38) if ring % 2 == 0 else Color(.67, .58, .5, fade * .35)
			draw_arc(center, radius, angle, angle + .72, 12, color, maxf(1.0, dimensions.x * .003), true)
	for i in range(12):
		var ray := Vector2.from_angle(float(i) * TAU / 12.0)
		var at: Vector2 = center + ray * dimensions.x * (.08 + elapsed * (.16 + float(i % 3) * .025))
		draw_line(at, at + ray * dimensions.x * .013, Color(.85, .7, .9, fade * .65), maxf(1.0, dimensions.x * .002), true)
