extends Control
## Presentation-only light and motes. The portrait below this layer is fixed;
## no mutant rig, sprite transform, or gameplay data is animated here.
var tint := Color("c46cff")
var _time := 0.0
var _redraw := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time = fposmod(_time + maxf(delta, 0.0), 300.0)
	_redraw += maxf(delta, 0.0)
	if _redraw >= 1.0 / 30.0:
		_redraw = fmod(_redraw, 1.0 / 30.0)
		queue_redraw()

func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var pulse := 0.5 + 0.5 * sin(_time * 1.3)
	# Diffused edge glow remains separate from the static frame texture.
	for layer in range(3, 0, -1):
		var inset := float(layer) * 2.0
		var opacity := (0.018 + pulse * 0.014) / float(layer)
		draw_rect(Rect2(Vector2(inset, inset), size - Vector2.ONE * inset * 2.0), Color(tint.r, tint.g, tint.b, opacity), false, 4.0)
	# Soft points rise without obscuring text or the central portrait.
	for i in range(25):
		var side := -1.0 if i % 2 == 0 else 1.0
		var spread := 0.34 + 0.1 * fposmod(float(i * 17), 11.0) / 11.0
		var progress := fposmod(_time * (0.035 + float(i % 4) * 0.009) + float(i) * 0.137, 1.0)
		var x := size.x * (0.5 + side * spread) + sin(_time * 0.8 + float(i)) * 3.0
		var pos := Vector2(x, size.y * (0.94 - progress * 0.88))
		var alpha := sin(progress * PI) * (0.28 + 0.22 * pulse)
		var radius := 1.0 + float(i % 3) * 0.5
		draw_circle(pos, radius * 2.6, Color(tint.r, tint.g, tint.b, alpha * 0.1))
		draw_circle(pos, radius, Color(tint.r, tint.g, tint.b, alpha))
	# A small glint travels down each metal edge, then fades before looping.
	for i in range(2):
		var progress := fposmod(_time * 0.095 + float(i) * 0.51, 1.0)
		var center := Vector2(size.x * (0.08 if i == 0 else 0.92), size.y * (0.12 + 0.76 * progress))
		var alpha := pow(sin(progress * PI), 2.0) * 0.55
		draw_circle(center, 7.0, Color(tint.r, tint.g, tint.b, alpha * 0.10))
		draw_line(center + Vector2(-4, 0), center + Vector2(4, 0), Color(1.0, 0.95, 0.8, alpha), 1.0, true)
		draw_line(center + Vector2(0, -7), center + Vector2(0, 7), Color(1.0, 0.95, 0.8, alpha), 1.0, true)
