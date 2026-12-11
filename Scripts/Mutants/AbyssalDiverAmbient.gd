extends Node2D
## Effect samples absolute rig time; master-image coordinates.
var clock: float = 0.0
var state: String = "idle"
var elapsed: float = 0.0
var power: float = 1.0
func sample(time: float, motion: String, at: float, level: float) -> void:
	clock = time
	state = motion
	elapsed = at
	power = level
	queue_redraw()
func _draw() -> void:
	var pulse: float = (.65 + .35 * sin(clock * 2.2)) * power
	for ring in range(4, 0, -1):
		draw_circle(Vector2(300, 145), 70.0 + ring * 8.0, Color(.05, .65, .8, .012 * pulse))
	for i in range(9):
		var phase: float = fposmod(clock * (.13 + i * .006) + i * .17, 1.0)
		var point := Vector2(300 + sin(clock * 1.3 + i * 2.1) * (20 + i * 3), 210 - phase * 145)
		var alpha: float = sin(phase * PI) * .34 * power
		draw_arc(point, 2.0 + i % 3, 0.0, TAU, 16, Color(.55, .98, 1.0, alpha), 1.0, true)
	for i in range(5):
		var phase: float = fposmod(clock * .24 + i * .22, 1.0)
		var point := Vector2(400 + sin(clock + i) * 25, 310 - phase * 85)
		draw_circle(point, 5.0 + phase * 7.0, Color(.4, .14, .62, sin(phase * PI) * .13 * power))
	if state == "hurt" or state == "defeat":
		var burst: float = (1.0 - smoothstep(.05, .8, elapsed)) if state == "hurt" else (smoothstep(.85, 1.25, elapsed) * (1.0 - smoothstep(1.3, 2.5, elapsed)))
		for i in range(10):
			var angle: float = i * TAU / 10.0 + clock * .4
			var at: Vector2 = Vector2(335, 310) + Vector2.from_angle(angle) * (25.0 + elapsed * 35.0)
			draw_line(at, at + Vector2.from_angle(angle) * 12.0, Color(.65, .98, 1.0, burst * .75), 2.0, true)
			draw_arc(at + Vector2(0, -elapsed * 20.0), 5.0, 0.0, TAU, 12, Color(.5, .9, 1.0, burst * .5), 1.0, true)
	if state == "flex":
		var visible: float = smoothstep(.35, .8, elapsed) * (1.0 - smoothstep(4.2, 4.9, elapsed))
		var point := Vector2(255 + 85 * smoothstep(.7, 3.7, elapsed), 145 + sin(elapsed * 2.0) * 16)
		draw_circle(point, 10.0, Color(.25, .9, 1.0, .1 * visible))
		draw_arc(point, 9.0, 0.0, TAU, 24, Color(.75, 1.0, 1.0, .8 * visible), 2.0, true)
		draw_circle(point + Vector2(-3, -3), 2.0, Color(1, 1, 1, visible))
