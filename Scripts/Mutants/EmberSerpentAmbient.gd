extends Node2D
## Local to a moving part; no timers or unsynchronized particles.
var mode: String = "spine"
var clock: float = 0.0
var state: String = "idle"
var elapsed: float = 0.0
var power: float = 1.0
func sample(time: float, motion: String, at: float, energy: float) -> void:
	clock = time
	state = motion
	elapsed = at
	power = energy
	queue_redraw()
func _draw() -> void:
	var intensity: float = power
	if state == "roar":
		intensity *= 1.0 + smoothstep(.25, .9, elapsed) * (1.0 - smoothstep(1.7, 2.7, elapsed)) * .7
	elif state.begins_with("attack"):
		intensity *= 1.0 + smoothstep(.25, 1.0, elapsed) * (1.0 - smoothstep(2.0, 2.8, elapsed)) * .6
	for i in range(8):
		var phase: float = fposmod(clock * (.25 + .016 * i) + i * .18, 1.0)
		var at := Vector2(sin(clock * 1.5 + i * 2.3) * (8.0 + phase * 17.0) + (i - 3.5) * 8.0, -phase * (35.0 + i * 3.0))
		var alpha: float = sin(phase * PI) * .42 * intensity
		draw_circle(at, 2.0 + (1.0 - phase) * 2.0, Color(.86, .25, .06, alpha))
		draw_line(at, at + Vector2(0, 5.0 + phase * 7.0), Color(.65, .16, .03, alpha * .55), 1.5, true)
	if mode == "head" and state == "roar":
		var alpha: float = smoothstep(.25, .9, elapsed) * (1.0 - smoothstep(1.7, 2.7, elapsed))
		for i in range(3):
			draw_arc(Vector2(75, 35), (12.0 + i * 17.0 + elapsed * 15.0), -.8, .8, 24, Color(.7, .22, .06, alpha * (.4 - i * .1)), 3.0, true)
	if mode == "head" and state == "flex":
		var alpha: float = smoothstep(.35, .9, elapsed) * (1.0 - smoothstep(4.0, 4.8, elapsed))
		var at := Vector2(70 + sin(elapsed * 1.7) * 24, 5 - elapsed * 7)
		draw_circle(at, 12.0, Color(.72, .2, .04, .16 * alpha))
		draw_circle(at, 4.0, Color(.95, .42, .1, .85 * alpha))
	if mode == "head" and state == "hurt":
		var flash: float = 1.0 - smoothstep(.05, .7, elapsed)
		for i in range(5):
			var ray := Vector2.from_angle(i * TAU / 5.0)
			draw_line(ray * 22.0, ray * (33.0 + elapsed * 12.0), Color(.8, .28, .08, flash * .7), 2.0, true)
