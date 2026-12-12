extends Node2D
## Attached to the orb sprite's joint; droplets follow its sampled transform.
var elapsed: float = 0.0
func sample(animation_state: String, at: float) -> void:
	visible = animation_state == "flex"
	elapsed = at
	queue_redraw()
func _draw() -> void:
	var amount: float = smoothstep(.35, .9, elapsed) * (1.0 - smoothstep(2.8, 3.7, elapsed))
	if amount <= 0.0:
		return
	for i in range(12):
		var angle: float = float(i) * TAU / 12.0 + elapsed * 1.6
		var radius: float = 94.0 + 10.0 * sin(elapsed * 2.0 + float(i))
		var point: Vector2 = Vector2.from_angle(angle) * radius
		var bubble: float = 3.0 + float(i % 3) * 1.4
		draw_arc(point, bubble, 0.0, TAU, 14, Color(.57, .95, 1.0, amount * .75), 1.8, true)
		draw_circle(point + Vector2(-bubble * .25, -bubble * .25), bubble * .22, Color(.9, 1.0, 1.0, amount * .8))
