extends Node2D
## Cosmetic hurt-only pressure ripple behind the suit; anchor is estimated.
var dimensions := Vector2(700, 660)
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
	var center := Vector2(-dimensions.x * .04, -dimensions.y * .55)
	for ring in range(3):
		var radius: float = dimensions.x * (.09 + elapsed * (.17 + float(ring) * .04))
		for segment in range(6):
			var angle: float = float(segment) * TAU / 6.0 + elapsed * .5
			draw_arc(center, radius, angle, angle + .72, 12, Color(.42, .88, .96, fade * .38), maxf(1.0, dimensions.x * .003), true)
	for i in range(12):
		var ray := Vector2.from_angle(float(i) * TAU / 12.0)
		var at: Vector2 = center + ray * dimensions.x * (.08 + elapsed * (.16 + float(i % 3) * .025))
		draw_arc(at, dimensions.x * .006, 0.0, TAU, 12, Color(.72, 1.0, 1.0, fade * .65), maxf(1.0, dimensions.x * .002), true)
