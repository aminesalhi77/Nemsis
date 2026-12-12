extends Node2D
## Flex-only diagnostic halo behind Mecha; center is estimated.
var dimensions := Vector2(740, 730)
var elapsed: float = 0.0
func setup(size: Vector2) -> void:
	dimensions = size
	visible = false
func sample(animation_state: String, at: float) -> void:
	visible = animation_state == "flex"
	elapsed = at
	queue_redraw()
func _draw() -> void:
	var amount: float = smoothstep(.5, 1.1, elapsed) * (1.0 - smoothstep(3.4, 4.4, elapsed))
	if amount <= 0.0:
		return
	var w: float = dimensions.x
	var center := Vector2(-w * .04, -dimensions.y * .56)
	for ring in range(3):
		var radius: float = w * (.20 + float(ring) * .055)
		for segment in range(8):
			var angle: float = float(segment) * TAU / 8.0 + elapsed * (.28 if ring % 2 == 0 else -.24)
			draw_arc(center, radius, angle, angle + .48, 10, Color(.30, .88, 1.0, amount * .32), maxf(1.0, w * .0025), true)
	for i in range(12):
		var angle: float = float(i) * TAU / 12.0 - elapsed * .25
		var point: Vector2 = center + Vector2.from_angle(angle) * w * .36
		draw_circle(point, w * .0025, Color(.65, .96, 1.0, amount * .55))
