extends Node2D
## Cosmetic light on top of the original artwork, no gameplay signals.
var clock: float = 0.0
var owner_rig: Node2D

func setup(rig: Node2D) -> void:
	owner_rig = rig

func _process(delta: float) -> void:
	clock = fposmod(clock + delta, 10.0)
	visible = is_instance_valid(owner_rig) and str(owner_rig.get("state")) != "defeat"
	if visible:
		queue_redraw()

func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(TAU * clock / 5.0)
	# Coordinates relative to the rig's bottom-centred origin.
	for center in [Vector2(-134, -478), Vector2(91, -468)]:
		draw_circle(center, 34.0 + 3.0 * pulse, Color(0.48, 1.0, 0.9, 0.025 + 0.025 * pulse))
		draw_circle(center, 12.0 + 2.0 * pulse, Color(0.8, 1.0, 0.97, 0.03 + 0.035 * pulse))

	# Listening gesture: a subtle expanding bell resonance, driven by the
	# same manually sampled clip clock rather than a separate timer.
	if is_instance_valid(owner_rig) and str(owner_rig.get("state")) == "flex":
		var age: float = float(owner_rig.get("elapsed")) - 2.0
		if age >= 0.0 and age < 1.5:
			var amount := 1.0 - age / 1.5
			var center := Vector2(-165, -648)
			for i in range(2):
				var radius := 35.0 + age * 24.0 + float(i) * 15.0
				draw_arc(center, radius, -1.2, 1.2, 32, Color(0.55, 1.0, 0.91, amount * 0.23), 2.0, true)
