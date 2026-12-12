extends Node2D
## Presentation-only crest, sampled from the personality animation clock.
var dimensions := Vector2(980, 815)
var elapsed: float = 0.0
func setup(size: Vector2) -> void:
	dimensions = size
	visible = false
func sample(animation_state: String, at: float) -> void:
	visible = animation_state == "flex"
	elapsed = at
	queue_redraw()
func _draw() -> void:
	var amount: float = smoothstep(.6, 1.3, elapsed) * (1.0 - smoothstep(3.3, 4.35, elapsed))
	if amount <= 0.0:
		return
	var w: float = dimensions.x
	var h: float = dimensions.y
	var center := Vector2(0, -h * .56)
	for ring in range(3):
		var radius: float = w * (.17 + float(ring) * .055)
		for part in range(5):
			var angle: float = float(part) * TAU / 5.0 + elapsed * (.45 if ring % 2 == 0 else -.4)
			draw_arc(center, radius, angle, angle + .62, 16, Color(.62, .32, .9, amount * .34), maxf(1.0, w * .0025), true)
	for i in range(12):
		var angle: float = float(i) * TAU / 12.0 - elapsed * .3
		var at: Vector2 = center + Vector2.from_angle(angle) * w * .32
		draw_circle(at, w * .003, Color(.83, .63, 1.0, amount * .48))
