extends Node2D
## Flex-only sampled ember halo; body-relative center is estimated.
var dimensions := Vector2(660, 730)
var elapsed: float = 0.0
func setup(size: Vector2) -> void:
	dimensions = size
	visible = false
func sample(animation_state: String, at: float) -> void:
	visible = animation_state == "flex"
	elapsed = at
	queue_redraw()
func _draw() -> void:
	var intensity: float = smoothstep(1.65, 2.2, elapsed) * (1.0 - smoothstep(3.05, 3.85, elapsed))
	if intensity <= 0.0:
		return
	var w: float = dimensions.x
	var center := Vector2(0, -dimensions.y * .53)
	for ring in range(3):
		var radius: float = w * (.17 + float(ring) * .07)
		for segment in range(7):
			var angle: float = float(segment) * TAU / 7.0 + elapsed * (0.35 if ring % 2 == 0 else -0.35)
			draw_arc(center, radius, angle, angle + .47, 12, Color(1.0, .31, .035, intensity * .35), maxf(1.0, w * .003), true)
	for i in range(14):
		var angle: float = float(i) * TAU / 14.0 + elapsed * .3
		var ray := Vector2.from_angle(angle)
		var point: Vector2 = center + ray * w * (.19 + .09 * fposmod(elapsed * .35 + float(i) / 14.0, 1.0))
		draw_line(point, point + ray * w * .018, Color(1.0, .66, .16, intensity * .7), maxf(1.0, w * .002), true)
