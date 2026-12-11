extends Node2D
## Celestial motes and the personality wisp, sampled from the rig clock.
## Master-image coordinates. Both layers share the same deterministic sample.
var foreground: bool = false
var clock: float = 0.0
var state: String = "idle"
var elapsed: float = 0.0
var defeat_duration: float = 3.5

func sample(time: float, motion: String, at: float, duration: float) -> void:
	clock = time
	state = motion
	elapsed = at
	defeat_duration = maxf(duration, .01)
	queue_redraw()

func _draw() -> void:
	if foreground:
		_draw_personality_wisp()
		return
	var fading: float = smoothstep(.4, defeat_duration * .9, elapsed) if state == "defeat" else 0.0
	# Quiet, sparse glints while alive; expand and rise during defeat.
	for i in range(14):
		var phase: float = fposmod(clock * (.18 + .015 * (i % 4)) + i * .17, 1.0)
		var spread: float = 65.0 + 90.0 * fading
		var pos := Vector2(340.0 + sin(i * 5.3 + clock * .7) * spread, 565.0 - phase * (360.0 + 100.0 * fading))
		if state == "hurt":
			var scatter: float = sin(clampf(elapsed / .9, 0.0, 1.0) * PI)
			pos += Vector2.from_angle(i * TAU / 14.0) * 55.0 * scatter
		var alpha: float = sin(phase * PI) * (.22 + .43 * fading)
		var r: float = (2.0 + float(i % 3)) * (1.0 + fading * .5)
		draw_circle(pos, r * 2.8, Color(.32, .75, 1.0, alpha * .09))
		draw_circle(pos, r, Color(.78, .95, 1.0, alpha))
		if i % 4 == 0:
			draw_line(pos + Vector2(-r * 2.0, 0), pos + Vector2(r * 2.0, 0), Color(.8, .95, 1.0, alpha * .5), 1.2, true)
	if state == "defeat" and fading > .01:
		var center := Vector2(340, 714)
		draw_set_transform(center, 0.0, Vector2(1.0, .2))
		for i in range(2):
			var phase: float = fposmod(elapsed * .42 + i * .5, 1.0)
			draw_arc(Vector2.ZERO, 45.0 + phase * 105.0, 0.0, TAU, 40, Color(.56, .86, 1.0, fading * (1.0 - phase) * .55), 2.3, true)
		draw_set_transform(Vector2.ZERO)

func _draw_personality_wisp() -> void:
	if state != "flex":
		return
	var visibility: float = smoothstep(.25, .8, elapsed) * (1.0 - smoothstep(4.3, 4.95, elapsed))
	if visibility <= .001:
		return
	var angle: float = elapsed * 2.25
	var near_hands: float = smoothstep(2.2, 3.1, elapsed)
	var orbit := Vector2(490 + cos(angle) * 65, 245 + sin(angle) * 38)
	var caught := Vector2(420, 535)
	var release: float = smoothstep(3.4, 4.1, elapsed)
	var point: Vector2 = orbit.lerp(caught, near_hands).lerp(Vector2(470, 245), release)
	var pulse: float = .8 + .2 * sin(clock * 8.0)
	draw_circle(point, 30.0 * pulse, Color(.22, .75, 1.0, .12 * visibility))
	draw_circle(point, 15.0 * pulse, Color(.53, .9, 1.0, .32 * visibility))
	draw_circle(point, 6.0 * pulse, Color(.94, 1.0, 1.0, .95 * visibility))
	for i in range(5):
		var orbit_angle: float = angle + i * TAU / 5.0
		var spark: Vector2 = point + Vector2.from_angle(orbit_angle) * (12.0 + release * 28.0)
		draw_circle(spark, 2.2, Color(.77, .96, 1.0, visibility * .8))
