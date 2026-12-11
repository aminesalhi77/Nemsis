extends Sprite2D
## Sprite offset places the root at (0, 0), so rotation pivots at the trunk.

func _ready() -> void:
	var phase: float = fposmod(absf(position.x * 0.013 + position.y * 0.021), 2.0)
	var wind: Tween = create_tween()
	wind.tween_interval(phase)
	wind.tween_callback(_start_wind)

func _start_wind() -> void:
	var wind: Tween = create_tween().set_loops()
	wind.tween_property(self, "rotation_degrees", -2.0, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	wind.tween_property(self, "rotation_degrees", 2.0, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
