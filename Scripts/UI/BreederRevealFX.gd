extends Control
## Decorative sequencing only. This layer does not know or choose the outcome.
## The reveal controller supplies presentation stages after a successful claim.
const REDRAW_INTERVAL := 0.05
var _rarity := "Common"
var _rarity_color := Color("4ca9ff")
var _stage := 0
var _stage_time := 0.0
var _time := 0.0
var _redraw := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true

func set_rarity(rarity: String) -> void:
	_rarity = rarity
	_rarity_color = {"Common": Color("4ca9ff"), "Rare": Color("ff9e36"), "Epic": Color("c46cff"), "Legendary": Color("ff4545")}.get(rarity, Color.WHITE)

func set_beat(stage: int) -> void:
	var next: int = clampi(stage, 0, 3)
	if next != _stage:
		_stage = next
		_stage_time = 0.0
		queue_redraw()

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var step: float = maxf(delta, 0.0)
	_time = fposmod(_time + step, 3600.0)
	_stage_time += step
	_redraw += step
	if _redraw >= REDRAW_INTERVAL:
		_redraw = fmod(_redraw, REDRAW_INTERVAL)
		queue_redraw()

func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var center := Vector2(size.x * 0.5, size.y * 0.47)
	var radius: float = minf(size.x, size.y) * 0.26
	var beat: float = maxf(0.0, 1.0 - _stage_time / 1.2) if _stage > 0 else 0.0
	var alpha: float = 0.07 + 0.07 * beat
	var arc_start: float = _time * 0.25
	draw_arc(center, radius, arc_start, arc_start + PI * 1.55, 64, Color(0.36, 1.0, 0.64, alpha), 2.0, true)
	draw_arc(center, radius * 0.86, -arc_start, -arc_start + PI * 1.15, 48, Color(0.28, 0.85, 0.92, alpha * 0.7), 1.5, true)
	for i in range(12):
		var phase: float = fposmod(_time * 0.11 + float(i) / 12.0, 1.0)
		var angle: float = float(i) * TAU / 12.0 + _time * 0.08
		var distance: float = radius * (0.76 + 0.4 * phase)
		var p: Vector2 = center + Vector2(cos(angle), sin(angle)) * distance
		var fade: float = sin(phase * PI)
		draw_circle(p, 1.2 + float(i % 2), Color(0.55, 1.0, 0.65, 0.12 * fade))

	# A different silhouette of light for each rarity, purely cosmetic.
	if _stage >= 2:
		var glow: float = maxf(0.0, 1.0 - _stage_time / 1.8)
		var c := Color(_rarity_color.r, _rarity_color.g, _rarity_color.b, 0.16 + glow * 0.3)
		var count: int = {"Common": 6, "Rare": 10, "Epic": 16, "Legendary": 24}.get(_rarity, 6)
		for i in range(count):
			var a: float = TAU * float(i) / float(count) + _time * (0.16 if _rarity != "Legendary" else -0.25)
			var direction := Vector2(cos(a), sin(a))
			var inner: float = radius * (0.64 + 0.15 * glow)
			var outer: float = radius * (0.8 + glow * (0.45 if _rarity in ["Epic", "Legendary"] else 0.2))
			draw_line(center + direction * inner, center + direction * outer, c, 1.5 if _rarity == "Common" else 2.5, true)
		if _rarity in ["Epic", "Legendary"]:
			draw_arc(center, radius * (0.64 + glow * 0.12), -_time * 0.4, TAU - _time * 0.4, 64, c, 3.0, true)
