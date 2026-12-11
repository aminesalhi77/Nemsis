extends Node2D
## Deterministic dark wisps and personality creature on the rig's clock.
## Coordinates are in Umbra's master image; foreground is a separate pass.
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
		_draw_playful_wisp()
		return
	var fading: float = smoothstep(.35, defeat_duration * .9, elapsed) if state == "defeat" else 0.0
	var ending: float = 1.0 - smoothstep(defeat_duration * .75, defeat_duration, elapsed) if state == "defeat" else 1.0
	for i in range(16):
		var phase: float = fposmod(clock * (.15 + .02 * (i % 4)) + i * .17, 1.0)
		var spread: float = 180.0 + 120.0 * fading
		var pos := Vector2(640.0 + sin(i * 4.7 + clock * .65) * spread, 570.0 - phase * (390.0 + 90.0 * fading))
		if state == "hurt":
			var scatter: float = sin(clampf(elapsed / .9, 0.0, 1.0) * PI)
			pos += Vector2.from_angle(i * TAU / 16.0) * 70.0 * scatter
		var alpha: float = sin(phase * PI) * (.14 + .35 * fading) * ending
		var radius: float = 4.0 + float(i % 4) * 2.0 + 9.0 * fading
		draw_circle(pos, radius * 2.5, Color(.12, .05, .23, alpha * .2))
		draw_circle(pos, radius, Color(.25, .09, .43, alpha * .65))
		if i % 3 == 0:
			draw_circle(pos + Vector2(0, -radius * .25), radius * .22, Color(.72, .3, 1.0, alpha))
	if state == "defeat" and fading > .01 and ending > .01:
		draw_set_transform(Vector2(640, 715), 0.0, Vector2(1.0, .18))
		var radius: float = lerpf(150.0, 4.0, smoothstep(.4, defeat_duration, elapsed))
		draw_circle(Vector2.ZERO, radius, Color(.12, .03, .2, fading * ending * .3))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(.55, .16, .8, fading * ending * .6), 3.0, true)
		draw_set_transform(Vector2.ZERO)

func _draw_playful_wisp() -> void:
	if state != "flex":
		return
	var visibility: float = smoothstep(.2, .75, elapsed) * (1.0 - smoothstep(4.0, 4.8, elapsed))
	if visibility <= .001:
		return
	var angle: float = elapsed * 2.0
	var near_hand: float = smoothstep(2.5, 3.6, elapsed)
	var orbit := Vector2(810.0 + cos(angle) * 95.0, 185.0 + sin(angle) * 65.0)
	var point: Vector2 = orbit.lerp(Vector2(1050, 415), near_hand)
	var radius: float = (20.0 + sin(clock * 7.0) * 3.0) * visibility
	draw_circle(point, radius * 2.2, Color(.19, .03, .33, .2 * visibility))
	draw_circle(point, radius, Color(.19, .07, .3, .9 * visibility))
	draw_circle(point + Vector2(-radius * .34, -radius * .05), radius * .15, Color(.54, .93, 1.0, visibility))
	draw_circle(point + Vector2(radius * .28, -radius * .05), radius * .15, Color(.54, .93, 1.0, visibility))
	for i in range(3):
		var trailing := point + Vector2(-24.0 - i * 13.0, sin(clock * 4.0 + i) * 10.0)
		draw_circle(trailing, radius * (.55 - i * .12), Color(.34, .1, .52, visibility * (.45 - i * .1)))
