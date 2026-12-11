extends Sprite2D
## Visual-only bob; sprite position is never registered as a map obstacle.
func _ready() -> void:
	var origin: float = position.y
	var delay: float = fposmod(absf(position.x * 0.017 + position.y * 0.023), 2.0)
	var start: Tween = create_tween()
	start.tween_interval(delay)
	start.tween_callback(func() -> void:
		var bob: Tween = create_tween().set_loops()
		bob.tween_property(self, "position:y", origin - 15.0, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		bob.tween_property(self, "position:y", origin, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	)
