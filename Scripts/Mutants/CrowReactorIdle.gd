extends Node2D
## Attached to the tank or the mask, sampled by the same clock as the body.
var mode: String = "tank"
var clock: float = 0.0
var state: String = "idle"
var elapsed: float = 0.0
func sample(time: float, motion: String, at: float) -> void:
	clock = time
	state = motion
	elapsed = at
	queue_redraw()
func _draw() -> void:
	var charge: float = smoothstep(.15, 1.05, elapsed) * (1.0 - smoothstep(1.9, 3.2, elapsed)) if state.begins_with("attack") else 0.0
	var leak: float = (1.0 - smoothstep(.12, 1.25, elapsed)) if state == "hurt" else 0.0
	var cycle: float = .65 + .35 * sin(clock * TAU / 6.0 - .6) + .35 * charge + .35 * leak
	if state == "defeat":
		cycle = lerpf(cycle + .6 * smoothstep(.25, .8, elapsed), .12, smoothstep(1.8, 4.0, elapsed))
	if mode == "eye":
		draw_circle(Vector2.ZERO, 18.0, Color(.45, .95, .08, .07 * cycle))
		draw_circle(Vector2.ZERO, 8.0, Color(.65, 1.0, .18, .12 * cycle))
		return
	if mode == "core":
		for i in range(4, 0, -1):
			draw_circle(Vector2.ZERO, 25.0 + i * 13.0, Color(.44, .88, .08, .012 * cycle))
		for i in range(7):
			var phase: float = fposmod(clock / 3.0 + i * .19, 1.0)
			var at := Vector2(sin(clock * TAU / 3.0 + i * 2.0) * 14.0, 25.0 - phase * 48.0)
			draw_circle(at, 2.0 + 2.0 * (1.0 - phase), Color(.68, .95, .24, sin(phase * PI) * .24 * cycle))
		return
	# A brief vent is timed to the pressure twitch around 7.5 seconds.
	var t: float = fposmod(clock, 12.0)
	var vent: float = smoothstep(6.85, 7.35, t) * (1.0 - smoothstep(8.1, 9.25, t))
	if state == "defeat":
		vent = smoothstep(.25, .8, elapsed) * (1.0 - smoothstep(1.8, 3.5, elapsed))
	if state.begins_with("attack"):
		vent = maxf(vent, charge)
	vent = maxf(vent, leak)
	# A deterministic, clock-sampled pressure burst and metal sparks.
	if leak > 0.0:
		# Hurt-only pressure pulse follows this surface-mapped vent.
		var pulse: float = 1.0 - smoothstep(.05, .65, elapsed)
		draw_arc(Vector2.ZERO, 12.0 + elapsed * 65.0, 0.0, TAU, 32, Color(.72, 1.0, .32, pulse * .65), 2.5, true)
		for i in range(14):
			var direction := Vector2.from_angle(-PI * .9 + float(i) * PI * .8 / 13.0)
			var distance: float = elapsed * (80.0 + float(i % 4) * 35.0)
			var point: Vector2 = direction * distance + Vector2(0, elapsed * elapsed * 28.0)
			draw_circle(point, 8.0 + elapsed * 20.0, Color(.48, .78, .20, leak * .11))
			if i % 2 == 0:
				draw_line(point, point - direction * (8.0 + elapsed * 8.0), Color(.83, 1.0, .36, leak * .8), 2.0, true)
	for i in range(10):
		var phase: float = fposmod(clock / 3.0 + i * .137, 1.0)
		var at := Vector2(sin(clock * TAU / 3.0 + i * 3.0) * (4.0 + phase * 17.0), -phase * (35.0 + i * 2.0))
		var alpha: float = sin(phase * PI) * (0.055 + .15 * vent)
		if state == "defeat":
			alpha *= 1.0 - smoothstep(2.5, 4.0, elapsed)
		draw_circle(at, 5.0 + phase * 12.0, Color(.55, .8, .25, alpha))
	for i in range(4):
		var phase: float = fposmod(clock / 3.0 + i * .29, 1.0)
		var at := Vector2(sin(i * 5.0 + clock * TAU / 3.0) * 15.0, -phase * 34.0)
		draw_line(at, at + Vector2(2, -5), Color(.85, 1.0, .45, sin(phase * PI) * vent * .5), 1.5, true)
