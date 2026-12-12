extends Node2D
## Cosmetic rainbow halo behind Prism during the personality clip only.
var dimensions := Vector2(600, 720)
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
	var center := Vector2(w * .08, -dimensions.y * .60)
	for ring in range(3):
		var radius: float = w * (.21 + float(ring) * .055)
		for segment in range(7):
			var angle: float = float(segment) * TAU / 7.0 + elapsed * (.38 if ring % 2 == 0 else -.32)
			var color := Color.from_hsv(fposmod(float(segment) / 7.0 + elapsed * .08, 1.0), .65, 1.0, amount * .35)
			draw_arc(center, radius, angle, angle + .55, 12, color, maxf(1.0, w * .003), true)
	for i in range(12):
		var angle: float = float(i) * TAU / 12.0 - elapsed * .3
		var point: Vector2 = center + Vector2.from_angle(angle) * w * .37
		var color := Color.from_hsv(fposmod(float(i) / 12.0 + elapsed * .08, 1.0), .55, 1.0, amount * .55)
		draw_circle(point, w * .003, color)
