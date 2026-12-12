extends Node2D
## Cosmetic halo behind Gravebound during the personality clip only.
var dimensions := Vector2(850, 950)
var elapsed: float = 0.0
func setup(size: Vector2) -> void:
	dimensions = size
	visible = false
func sample(animation_state: String, at: float) -> void:
	visible = animation_state == "flex"
	elapsed = at
	queue_redraw()
func _draw() -> void:
	var amount: float = smoothstep(.55, 1.35, elapsed) * (1.0 - smoothstep(3.1, 4.35, elapsed))
	if amount <= 0.0:
		return
	var w: float = dimensions.x
	var center := Vector2(0, -dimensions.y * .64)
	for ring in range(3):
		var radius: float = w * (.21 + float(ring) * .055)
		for segment in range(6):
			var angle: float = float(segment) * TAU / 6.0 + elapsed * (.38 if ring % 2 == 0 else -.32)
			draw_arc(center, radius, angle, angle + .58, 12, Color(.59, .25, .76, amount * .33), maxf(1.0, w * .003), true)
	for i in range(12):
		var angle: float = float(i) * TAU / 12.0 - elapsed * .3
		var point: Vector2 = center + Vector2.from_angle(angle) * w * .37
		draw_circle(point, w * .003, Color(.82, .57, .95, amount * .5))
