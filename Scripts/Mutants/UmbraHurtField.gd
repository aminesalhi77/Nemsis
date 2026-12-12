extends Node2D
## Cosmetic hurt-only shadow ripple; center is estimated, not a hit point.
var dimensions := Vector2(1280, 740)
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
	var w: float = dimensions.x
	var center := Vector2(0, -dimensions.y * .55)
	for ring in range(3):
		var radius: float = w * (.08 + elapsed * (.13 + float(ring) * .03))
		for segment in range(6):
			var angle: float = float(segment) * TAU / 6.0 + elapsed * .3
			draw_arc(center, radius, angle, angle + .65, 12, Color(.58, .28, .82, fade * .38), maxf(1.0, w * .002), true)
	for i in range(12):
		var ray := Vector2.from_angle(float(i) * TAU / 12.0)
		var point: Vector2 = center + ray * w * (.08 + elapsed * (.14 + float(i % 3) * .025))
		draw_line(point, point + ray * w * .01, Color(.78, .53, .95, fade * .7), maxf(1.0, w * .0015), true)
