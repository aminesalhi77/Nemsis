extends Node2D
## A restrained layered glow on the existing reactor, not a new light source.
var radius: float = 32.0
var _time: float = 0.0
var _energy: float = 1.0

func tick(delta: float, defeated: bool) -> void:
	_time += delta
	_energy = move_toward(_energy, 0.0 if defeated else 1.0, delta * 2.0)
	queue_redraw()

func _draw() -> void:
	var pulse: float = (0.75 + 0.25 * sin(_time * 2.2)) * _energy
	for i in range(6, 0, -1):
		draw_circle(Vector2.ZERO, radius * float(i) / 4.0, Color(0.1, 1.0, 1.0, 0.018 * pulse))
