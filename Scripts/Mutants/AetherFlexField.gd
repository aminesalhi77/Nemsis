extends Node2D
## Flex-only celestial halo behind Aether; center is estimated.
var dimensions := Vector2(680, 743)
var elapsed: float = 0.0
func setup(size: Vector2) -> void:
	dimensions = size
	visible = false
func sample(animation_state: String, at: float) -> void:
	visible = animation_state == "flex"
	elapsed = at
	queue_redraw()
func _draw() -> void:
	var amount: float = smoothstep(.5, 1.1, elapsed) * (1.0 - smoothstep(3.5, 4.5, elapsed))
	if amount <= 0.0:
		return
	var w: float = dimensions.x
	var center := Vector2(w * .06, -dimensions.y * .58)
	for ring in range(3):
		var radius: float = w * (.20 + float(ring) * .055)
		for segment in range(7):
			var angle: float = float(segment) * TAU / 7.0 + elapsed * (.28 if ring % 2 == 0 else -.24)
			draw_arc(center, radius, angle, angle + .5, 10, Color(.55, .89, 1.0, amount * .32), maxf(1.0, w * .0025), true)
	for i in range(12):
		var angle: float = float(i) * TAU / 12.0 - elapsed * .25
		var point: Vector2 = center + Vector2.from_angle(angle) * w * .36
		draw_circle(point, w * .0025, Color(.82, .97, 1.0, amount * .55))
