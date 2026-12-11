extends Node2D
## Presentation-only dust on the shared rig clock; master-image coordinates.
var clock: float = 0.0
var state: String = "idle"
var elapsed: float = 0.0

func sample(time: float, motion: String, at: float) -> void:
	clock = time
	state = motion
	elapsed = at
	queue_redraw()

func _draw() -> void:
	if state == "hurt":
		var fade: float = 1.0 - smoothstep(.06, .55, elapsed)
		for i in range(9):
			var velocity := Vector2((float(i) - 4.0) * 24.0, -35.0 - float(i % 3) * 18.0)
			var point: Vector2 = Vector2(495, 340) + velocity * elapsed + Vector2(0, 70.0 * elapsed * elapsed)
			var size: float = 3.0 + float(i % 3)
			var chip := PackedVector2Array([point + Vector2(-size, size), point + Vector2(0, -size), point + Vector2(size, size)])
			draw_colored_polygon(chip, Color(.62, .51, .35, fade * .8))
		return
	var intensity: float = .18
	if state.begins_with("attack"):
		intensity = (1.0 - smoothstep(.62, 1.45, elapsed)) * smoothstep(.48, .64, elapsed)
	elif state == "defeat":
		intensity = (1.0 - smoothstep(1.2, 2.7, elapsed)) * smoothstep(.9, 1.2, elapsed)
	elif state != "idle":
		intensity = 0.0
	if intensity <= .001:
		return
	for i in range(12):
		var phase: float = fposmod(clock * (.34 + .025 * (i % 4)) + i * .17, 1.0)
		var x: float = 485.0 + (float(i) - 5.5) * (11.0 + phase * 6.0)
		var y: float = 716.0 - phase * (18.0 + (i % 3) * 5.0)
		var radius: float = 3.0 + phase * (6.0 + (i % 3) * 2.0)
		draw_circle(Vector2(x, y), radius, Color(.52, .43, .31, intensity * sin(phase * PI) * .28))
