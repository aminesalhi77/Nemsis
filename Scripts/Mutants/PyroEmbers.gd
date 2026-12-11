extends Node2D
## Small deterministic embers; the rig's clock also drives scrubbing/pause.
var origins: Array = []
var clock: float = 0.0
var strength: float = 1.0

func sample(time: float, intensity: float) -> void:
	clock = time
	strength = intensity
	queue_redraw()

func _draw() -> void:
	for i in range(origins.size()):
		var origin := Vector2(float(origins[i][0]), float(origins[i][1]))
		for spark in range(3):
			var phase: float = fposmod(clock * (0.38 + 0.06 * spark) + i * 0.23 + spark * 0.34, 1.0)
			var fade: float = sin(phase * PI) * strength
			var drift := Vector2(sin(clock * 2.4 + i * 4.0 + spark) * (4.0 + phase * 5.0), -phase * (28.0 + spark * 8.0))
			var pos: Vector2 = origin + drift
			draw_circle(pos, 1.2 + (1.0 - phase), Color(1.0, 0.32 + 0.3 * (1.0 - phase), 0.07, fade * 0.65))
			draw_line(pos, pos + Vector2(0, 4.0 + 4.0 * phase), Color(1.0, 0.49, 0.1, fade * 0.35), 1.1, true)
