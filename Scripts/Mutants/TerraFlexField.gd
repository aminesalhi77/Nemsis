extends Node2D
## Flex-only stone halo behind Terra; center is estimated.
var dimensions := Vector2(990, 755)
var elapsed: float = 0.0
func setup(size: Vector2) -> void:
	dimensions = size
	visible = false
func sample(animation_state: String, at: float) -> void:
	visible = animation_state == "flex"
	elapsed = at
	queue_redraw()
func _draw() -> void:
	var amount: float = smoothstep(.4, .9, elapsed) * (1.0 - smoothstep(2.8, 3.65, elapsed))
	if amount <= 0.0:
		return
	var w: float = dimensions.x
	var center := Vector2(0, -dimensions.y * .53)
	for ring in range(3):
		var radius: float = w * (.20 + float(ring) * .05)
		for segment in range(7):
			var angle: float = float(segment) * TAU / 7.0 + elapsed * (.22 if ring % 2 == 0 else -.18)
			draw_arc(center, radius, angle, angle + .50, 10, Color(.69, .57, .37, amount * .32), maxf(1.0, w * .0025), true)
	for i in range(10):
		var angle: float = float(i) * TAU / 10.0 - elapsed * .22
		var point: Vector2 = center + Vector2.from_angle(angle) * w * .34
		draw_circle(point, w * .0025, Color(.82, .72, .48, amount * .5))
