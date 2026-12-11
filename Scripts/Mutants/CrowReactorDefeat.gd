extends Node2D
## Deterministic defeat accents: surface-bound reactor and floor-bound impact.
var active: bool = false
var elapsed: float = 0.0
var reactor := Vector2.ZERO

func sample(motion: String, at: float, point: Vector2) -> void:
	active = motion == "defeat"
	elapsed = at
	reactor = point
	queue_redraw()

func _draw() -> void:
	if not active:
		return
	var surge: float = smoothstep(.25, .8, elapsed) * (1.0 - smoothstep(1.25, 2.25, elapsed))
	if surge > 0.0:
		for i in range(5, 0, -1):
			draw_circle(reactor, (5.0 - i) * 32.0 + 80.0, Color(.52, 1.0, .15, surge * .035))
		for i in range(5):
			var radius: float = 55.0 + float(i) * 32.0 + elapsed * 35.0
			var start: float = elapsed * (1.2 if i % 2 == 0 else -1.0) + float(i)
			draw_arc(reactor, radius, start, start + PI * 1.45, 40, Color(.73, 1.0, .34, surge * .65), 4.0, true)
		for i in range(26):
			var phase: float = fposmod(elapsed * .9 + float(i) * .173, 1.0)
			var angle: float = float(i) * TAU / 26.0 + sin(float(i) * 5.0) * .2
			var direction := Vector2.from_angle(angle)
			var point: Vector2 = reactor + direction * (50.0 + phase * 280.0) + Vector2(0, phase * phase * 60.0)
			var fade: float = surge * sin(phase * PI)
			draw_circle(point, 10.0 + phase * 28.0, Color(.36, .65, .18, fade * .13))
			draw_line(point, point - direction * (12.0 + phase * 22.0), Color(.88, 1.0, .48, fade * .9), 3.0, true)
	var age: float = elapsed - 1.7
	if age >= 0.0 and age < 1.3:
		var fade: float = 1.0 - smoothstep(.1, 1.3, age)
		# A flattened ring remains on the floor, independent of the falling body.
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, .22))
		for i in range(3):
			draw_arc(Vector2.ZERO, 55.0 + age * (260.0 + i * 65.0), 0.0, TAU, 64, Color(.64, .95, .3, fade * .5), 5.0, true)
		draw_set_transform(Vector2.ZERO)
		for i in range(16):
			var direction: float = -1.0 if i % 2 == 0 else 1.0
			var point := Vector2(direction * age * (100.0 + float(i) * 19.0), -age * (30.0 + float(i % 4) * 25.0))
			draw_circle(point, 25.0 + age * 45.0, Color(.42, .61, .25, fade * .12))
