extends Node2D
## Cosmetic hurt-only stone ripple; center is estimated, not a hit point.
var dimensions := Vector2(990, 755)
var elapsed: float = 0.0
func setup(size: Vector2) -> void:
	dimensions = size
	visible = false
func sample(animation_state: String, at: float) -> void:
	visible = animation_state == "hurt"
	elapsed = at
	queue_redraw()
func _draw() -> void:
	var fade: float = 1.0 - smoothstep(.04, .65, elapsed)
	if fade <= 0.0:
		return
	var w: float = dimensions.x
	var center := Vector2(0, -dimensions.y * .55)
	for ring in range(3):
		var radius: float = w * (.10 + elapsed * (.15 + float(ring) * .04))
		for segment in range(6):
			var angle: float = float(segment) * TAU / 6.0 + elapsed * .3
			var color := Color(.56, .79, .42, fade * .32) if ring == 1 else Color(.71, .60, .43, fade * .38)
			draw_arc(center, radius, angle, angle + .65, 12, color, maxf(1.0, w * .0025), true)
	for i in range(12):
		var ray := Vector2.from_angle(float(i) * TAU / 12.0)
		var point: Vector2 = center + ray * w * (.09 + elapsed * (.17 + float(i % 3) * .03))
		draw_line(point, point + ray * w * .012, Color(.85, .76, .56, fade * .7), maxf(1.0, w * .002), true)
