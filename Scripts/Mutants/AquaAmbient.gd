extends Node2D
## Deterministic presentation: bubbles, personality droplets and defeat pool.
## Origin is the top-left of the master image; the rig supplies its clock.
var clock: float = 0.0
var state: String = "idle"
var elapsed: float = 0.0
var defeat_duration: float = 3.0

func sample(time: float, motion: String, at: float, duration: float) -> void:
	clock = time
	state = motion
	elapsed = at
	defeat_duration = maxf(duration, 0.01)
	queue_redraw()

func _draw() -> void:
	var collapse: float = smoothstep(0.45, defeat_duration * .9, elapsed) if state == "defeat" else 0.0
	if collapse > 0.01:
		var center := Vector2(445, 905)
		draw_set_transform(center, 0.0, Vector2(1.0, .22))
		draw_circle(Vector2.ZERO, 116.0 * collapse, Color(.03, .31, .42, .5 * collapse))
		draw_circle(Vector2.ZERO, 77.0 * collapse, Color(.09, .58, .69, .32 * collapse))
		for i in range(2):
			var phase: float = fposmod(elapsed * .65 + i * .5, 1.0)
			draw_arc(Vector2.ZERO, (45.0 + phase * 95.0) * collapse, 0, TAU, 40, Color(.55, .94, 1.0, (1.0 - phase) * .65 * collapse), 3.0, true)
		draw_set_transform(Vector2.ZERO)
	if state == "defeat":
		return
	var playfulness: float = smoothstep(.4, 1.1, elapsed) * (1.0 - smoothstep(2.9, 3.9, elapsed)) if state == "flex" else 0.0
	var origins: Array[Vector2] = [Vector2(268, 215), Vector2(491, 195), Vector2(130, 210)]
	for i in range(9):
		var phase: float = fposmod(clock * (.28 + .03 * (i % 3)) + i * .19, 1.0)
		var origin: Vector2 = origins[i % origins.size()]
		var drift := Vector2(sin(clock * 1.7 + i * 4.1) * (6.0 + 10.0 * phase), -phase * (38.0 + 35.0 * playfulness))
		var radius: float = 2.5 + float(i % 3) + playfulness * 2.0
		var alpha: float = sin(phase * PI) * (.3 + .42 * playfulness)
		draw_arc(origin + drift, radius, 0, TAU, 16, Color(.6, .95, 1.0, alpha), 1.2, true)
		draw_circle(origin + drift + Vector2(-radius * .3, -radius * .3), radius * .22, Color(.9, 1.0, 1.0, alpha))
