extends Control
## Lab-only construction, upgrade and repair studies; the dark building shape
## is a scale reference, not a game building. Never modifies world/game state.
const COUNT := 24
const DURATION := 1.6
var style := 0
var force_fallback := false
var elapsed := 0.0
var _native: RefCounted

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not force_fallback and ClassDB.class_exists("NemsisCampaignFX"):
		var candidate := ClassDB.instantiate("NemsisCampaignFX") as RefCounted
		if candidate and candidate.has_method("sample_building_motes"):
			_native = candidate
	queue_redraw()

func _process(delta: float) -> void:
	if elapsed < DURATION:
		elapsed = minf(elapsed + maxf(delta, 0.0), DURATION)
		queue_redraw()

func _draw() -> void:
	var unit := minf(size.x, size.y) / 500.0
	if unit <= 0.0:
		return
	var center := size * Vector2(0.5, 0.51)
	var radius := 120.0 * unit
	# Neutral stand-in so the effect can be judged against a building silhouette.
	var building := PackedVector2Array([center + Vector2(-0.52, 0.58) * radius, center + Vector2(-0.52, -0.25) * radius, center + Vector2(0.0, -0.65) * radius, center + Vector2(0.52, -0.25) * radius, center + Vector2(0.52, 0.58) * radius])
	draw_colored_polygon(building, Color("243142"))
	var outline := building.duplicate()
	outline.append(building[0])
	draw_polyline(outline, Color("52687a"), 2.0 * unit, true)
	if elapsed >= DURATION:
		return
	var t := clampf(elapsed / DURATION, 0.0, 1.0)
	var envelope := maxf(0.0, sin(PI * t))
	var motes := PackedFloat32Array()
	if _native:
		motes = _native.call("sample_building_motes", t, style, COUNT)
	if motes.size() != COUNT * 4:
		motes = _fallback(t)
	if style == 0:
		# Scanning horizontal construction beam climbs through the frame.
		var y := (0.62 - t * 1.25) * radius
		draw_line(center + Vector2(-0.64 * radius, y), center + Vector2(0.64 * radius, y), Color(0.3, 0.85, 1.0, envelope * 0.65), 3.0 * unit, true)
		for side in [-1.0, 1.0]:
			draw_line(center + Vector2(side * 0.64, -0.7) * radius, center + Vector2(side * 0.64, 0.7) * radius, Color(0.28, 0.72, 0.96, envelope * 0.4), 1.5 * unit, true)
	elif style == 1:
		# Two elliptical rings rise and contract around the building.
		for ring in range(2):
			var phase := fposmod(t + float(ring) * 0.5, 1.0)
			var a := envelope * sin(PI * phase)
			draw_set_transform(center + Vector2(0.0, (0.6 - phase * 1.2) * radius), 0.0, Vector2(1.0, 0.28))
			draw_arc(Vector2.ZERO, radius * (0.7 - 0.12 * phase), 0.0, TAU, 48, Color(1.0, 0.7, 0.17, a), 3.5 * unit, true)
			draw_set_transform(Vector2.ZERO)
	else:
		# Localized repair sparks and a short restoring cross.
		var cross := 16.0 * unit * envelope
		var c := center + Vector2(0.0, -0.12 * radius)
		draw_line(c + Vector2(-cross, 0), c + Vector2(cross, 0), Color(0.65, 1.0, 0.72, envelope), 4.0 * unit, true)
		draw_line(c + Vector2(0, -cross), c + Vector2(0, cross), Color(0.65, 1.0, 0.72, envelope), 4.0 * unit, true)
	for i in range(COUNT):
		var j := 4 * i
		var point := center + Vector2(motes[j], motes[j + 1]) * radius
		var a := motes[j + 2]
		var r := 4.0 * unit * motes[j + 3]
		if style == 0:
			draw_line(point - Vector2(0, r * 2.0), point + Vector2(0, r), Color(0.55, 0.9, 1.0, a), 2.0 * unit, true)
		elif style == 1:
			var diamond := PackedVector2Array([point + Vector2(0, -r * 1.5), point + Vector2(r, 0), point + Vector2(0, r * 1.5), point - Vector2(r, 0)])
			draw_colored_polygon(diamond, Color(1.0, 0.78, 0.3, a))
		else:
			var direction := (point - center).normalized()
			draw_line(point - direction * r, point + direction * r * 1.8, Color(0.65, 1.0, 0.7, a), 2.0 * unit, true)

func _fallback(t: float) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for i in range(COUNT):
		var seed := float(i) / float(COUNT - 1)
		var life := fposmod(t * 1.15 + seed * 0.85, 1.0)
		var point := Vector2.ZERO
		if style == 0:
			point = Vector2((0.58 if i % 2 != 0 else -0.58) + sin(t * 5.0 + float(i)) * 0.04, 0.7 - life * 1.4)
		elif style == 1:
			var angle := seed * 4.0 * PI + t * 4.0
			point = Vector2(cos(angle) * (0.60 - 0.15 * life), 0.7 - life * 1.4 + sin(angle) * 0.12)
		else:
			var angle := float(i) * 2.399963229728653
			var reach := 0.1 + life * (0.35 + 0.08 * float(i % 4))
			point = Vector2(cos(angle) * reach, sin(angle) * reach + 0.25 * life * life)
		result.append_array(PackedFloat32Array([point.x, point.y, sin(PI * t) * sin(PI * life), 0.75 + 0.15 * float(i % 3)]))
	return result
