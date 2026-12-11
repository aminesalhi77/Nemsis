extends Node2D
## Local to head or staff so spectral effects follow the posed part.
var staff_mode: bool = false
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
	var pulse: float = (.7 + .3 * sin(clock * 2.4)) * power
	if staff_mode:
		for i in range(4, 0, -1):
			draw_circle(Vector2.ZERO, 17.0 + i * 10.0, Color(.65, .2, .95, .025 * pulse))
		for i in range(7):
			var phase: float = fposmod(clock * .18 + i * .22, 1.0)
			var point := Vector2(sin(clock * 1.6 + i) * (18 + phase * 20), -phase * 75.0)
			draw_circle(point, 3.0 + phase * 5.0, Color(.57, .24, .8, sin(phase * PI) * .2 * power))
		return
	for center in [Vector2(-17, 0), Vector2(15, 0)]:
		draw_circle(center, 7.0, Color(.7, .3, 1.0, .15 * pulse))
		draw_circle(center, 2.0, Color(.92, .7, 1.0, .65 * pulse))
	if state == "flex":
		var alpha: float = smoothstep(.5, 1.0, elapsed) * (1.0 - smoothstep(3.7, 4.8, elapsed))
		var point := Vector2(sin(elapsed * 2.2) * 20, -65 - sin(elapsed * 1.7) * 12)
		draw_circle(point, 13.0, Color(.55, .14, .75, .15 * alpha))
		draw_circle(point, 5.0, Color(.83, .52, 1.0, .75 * alpha))
	if state == "hurt" or state == "defeat":
		var flash: float = (1.0 - smoothstep(.05, .7, elapsed)) if state == "hurt" else (smoothstep(.8, 1.2, elapsed) * (1.0 - smoothstep(1.3, 2.5, elapsed)))
		for i in range(8):
			var ray := Vector2.from_angle(i * TAU / 8.0)
			var at: Vector2 = ray * (30.0 + elapsed * 25.0)
			draw_line(at, at + ray * 9.0, Color(.9, .7, .5, flash * .7), 2.0, true)
