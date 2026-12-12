extends Node2D
## Cosmetic crown crest, visible only during the king's personality action.
var dimensions := Vector2(840, 919)
var elapsed: float = 0.0
func setup(size: Vector2) -> void:
	dimensions = size
	visible = false
func sample(animation_state: String, at: float) -> void:
	visible = animation_state == "flex"
	elapsed = at
	queue_redraw()
func _draw() -> void:
	var amount: float = smoothstep(.65, 1.5, elapsed) * (1.0 - smoothstep(3.0, 4.3, elapsed))
	if amount <= 0.0:
		return
	var w: float = dimensions.x
	var center := Vector2(w * .07, -dimensions.y * .63)
	for ring in range(3):
		var radius: float = w * (.21 + float(ring) * .05)
		for part in range(7):
			var angle: float = float(part) * TAU / 7.0 + elapsed * (.4 if ring % 2 == 0 else -.35)
			draw_arc(center, radius, angle, angle + .55, 12, Color(.68, .33, .89, amount * .38), maxf(1.0, w * .003), true)
	for i in range(14):
		var angle: float = float(i) * TAU / 14.0 - elapsed * .28
		var at: Vector2 = center + Vector2.from_angle(angle) * w * .36
		draw_circle(at, w * .003, Color(.87, .66, 1.0, amount * .55))
