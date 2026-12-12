extends Node2D
## Cosmetic hurt-only ripple and spray; center is estimated, not a hit point.
var dimensions := Vector2(890, 940)
var elapsed: float = 0.0
func setup(size: Vector2) -> void:
	dimensions = size
	visible = false
func sample(animation_state: String, at: float) -> void:
	visible = animation_state == "hurt"
	elapsed = at
	queue_redraw()
func _draw() -> void:
	var fade: float = 1.0 - smoothstep(.04, .6, elapsed)
	if fade <= 0.0:
		return
	var w: float = dimensions.x
	var center := Vector2(-w * .04, -dimensions.y * .55)
	for ring in range(3):
		var radius: float = w * (.09 + elapsed * (.16 + float(ring) * .04))
		for segment in range(6):
			var angle: float = float(segment) * TAU / 6.0 + elapsed * .4
			draw_arc(center, radius, angle, angle + .68, 12, Color(.47, .91, 1.0, fade * .38), maxf(1.0, w * .0025), true)
	for i in range(14):
		var ray := Vector2.from_angle(float(i) * TAU / 14.0)
		var point: Vector2 = center + ray * w * (.08 + elapsed * (.18 + float(i % 3) * .03))
		draw_line(point, point + ray * w * .012, Color(.72, .98, 1.0, fade * .7), maxf(1.0, w * .002), true)
