extends Node2D
## Reactor shimmer is idle-only, attached to Cheester's torso and rendered in
## master-art units. It never owns combat timing, damage, or actor movement.
var _time: float = 0.0
var _visibility: float = 0.0

func deactivate() -> void:
	_visibility = 0.0
	visible = false

func tick(delta: float, is_idle: bool) -> void:
	_time += maxf(0.0, delta)
	_visibility = move_toward(_visibility, 1.0 if is_idle else 0.0, maxf(0.0, delta) * 3.0)
	visible = _visibility > 0.001
	if visible:
		queue_redraw()

func _draw() -> void:
	var pulse: float = 0.65 + 0.35 * sin(_time * 1.5)
	var alpha: float = _visibility * pulse
	# Small broken, rotating concentric arcs frame the existing cyan reactor.
	for i in range(3):
		var radius: float = 46.0 + float(i) * 12.0
		var angle: float = _time * (0.45 if i % 2 == 0 else -0.35) + float(i) * 2.0
		draw_arc(Vector2.ZERO, radius, angle, angle + 1.35, 20, Color(0.3, 0.95, 1.0, alpha * (0.32 - float(i) * 0.07)), 3.0, true)
	# A few short-lived sparks, deterministic and contained near the core.
	for i in range(5):
		var phase: float = fposmod(_time * 0.35 + float(i) / 5.0, 1.0)
		var angle: float = float(i) * TAU / 5.0 + _time * 0.12
		var point := Vector2(cos(angle), sin(angle)) * (48.0 + phase * 50.0)
		var sparkle: float = sin(phase * PI) * alpha
		draw_circle(point, 2.8 * (1.0 - phase * 0.5), Color(0.55, 1.0, 1.0, sparkle * 0.7))
