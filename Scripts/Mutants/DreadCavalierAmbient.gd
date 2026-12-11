extends Node2D
## Parented to posed body parts; effects are sampled by the rig's shared clock.
var mode: String = "horse"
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
	var pulse: float = (.7 + .3 * sin(clock * (2.1 if mode == "horse" else 2.7))) * power
	if mode == "horse" or mode == "rider":
		draw_circle(Vector2.ZERO, 13.0, Color(.55, .2, .9, .11 * pulse))
		draw_circle(Vector2.ZERO, 4.0, Color(.9, .7, 1.0, .8 * pulse))
	if mode == "mane" or mode == "scythe":
		for i in range(10):
			var phase: float = fposmod(clock * (.2 + i * .008) + i * .21, 1.0)
			var at := Vector2(sin(clock * 1.6 + i * 2.0) * (20.0 + phase * 15.0), -phase * 70.0)
			draw_circle(at, 4.0 + phase * 7.0, Color(.5, .2, .8, sin(phase * PI) * .18 * power))
			draw_circle(at, 2.0, Color(.8, .5, 1.0, sin(phase * PI) * .35 * power))
	if state == "flex" and mode == "horse":
		var alpha: float = smoothstep(.5, 1.1, elapsed) * (1.0 - smoothstep(3.7, 4.8, elapsed))
		var at := Vector2(-20 - sin(elapsed * 2.0) * 15.0, -30 + cos(elapsed * 2.0) * 10.0)
		draw_circle(at, 10, Color(.6, .2, .9, .15 * alpha))
		draw_circle(at, 4, Color(.86, .62, 1.0, .7 * alpha))
	if state == "hurt" and mode == "horse":
		var flash: float = 1.0 - smoothstep(.05, .7, elapsed)
		for i in range(6):
			var ray := Vector2.from_angle(i * TAU / 6.0)
			draw_line(ray * 25.0, ray * (35.0 + elapsed * 15.0), Color(.86, .65, 1.0, flash * .65), 2.0, true)
