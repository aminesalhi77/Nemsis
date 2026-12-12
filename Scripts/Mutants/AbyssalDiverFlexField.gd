extends Node2D
## Cosmetic pressure halo behind the suit during the personality clip only.
var dimensions := Vector2(700, 660)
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
	var center := Vector2(-w * .07, -dimensions.y * .66)
	for ring in range(3):
		var radius: float = w * (.20 + float(ring) * .05)
		for segment in range(5):
			var angle: float = float(segment) * TAU / 5.0 + elapsed * (.36 if ring % 2 == 0 else -.3)
			draw_arc(center, radius, angle, angle + .65, 12, Color(.3, .82, .92, amount * .32), maxf(1.0, w * .003), true)
	for i in range(10):
		var phase: float = fposmod(elapsed * .35 + float(i) / 10.0, 1.0)
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var point := center + Vector2(side * w * (.25 + phase * .08), -phase * dimensions.y * .2)
		draw_arc(point, w * (.004 + phase * .006), 0.0, TAU, 16, Color(.68, 1.0, 1.0, amount * sin(phase * PI) * .55), maxf(1.0, w * .002), true)
