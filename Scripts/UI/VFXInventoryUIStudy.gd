extends Control
## Unavailable, tooltip, pickup and placement interaction studies.
## Reference art is optional; the visual never mutates an item or save.
const UIDetails = preload("res://Scripts/UI/VFXInteractionDetails.gd")
const COUNT := 16
const DURATION := 0.85
var style := 0
var show_reference := true
var force_fallback := false
var elapsed := 0.0
var _native: RefCounted

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not force_fallback and ClassDB.class_exists("NemsisCampaignFX"):
		var candidate := ClassDB.instantiate("NemsisCampaignFX") as RefCounted
		if candidate and candidate.has_method("sample_ui_motes"):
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
	var t := clampf(elapsed / DURATION, 0.0, 1.0)
	var fade := maxf(0.0, sin(PI * t))
	var center := size * 0.5
	var size_px := Vector2(110, 110) * unit
	var rect := Rect2(center - size_px * 0.5, size_px)
	if show_reference:
		draw_rect(rect, Color("283449"))
		draw_rect(rect, Color("788491"), false, 2.0 * unit, true)
	if style == 0:
		# A damped horizontal shake and brief unavailable cross.
		var shift := sin(t * 24.0) * (1.0 - t) * 8.0 * unit
		var p := center + Vector2(shift, 0)
		draw_line(p + Vector2(-15, -15) * unit, p + Vector2(15, 15) * unit, Color(1.0, 0.42, 0.34, fade), 4.0 * unit, true)
		draw_line(p + Vector2(15, -15) * unit, p + Vector2(-15, 15) * unit, Color(1.0, 0.42, 0.34, fade), 4.0 * unit, true)
	elif style == 1 and show_reference:
		# Tooltip rises into view; this is a mock, not a live tooltip.
		var slide := (1.0 - (1.0 - t) * (1.0 - t))
		var pos := center + Vector2(55, -90 - 25 * slide) * unit
		var box := Rect2(pos, Vector2(145, 65) * unit)
		draw_rect(box, Color(0.11, 0.15, 0.21, slide * 0.95))
		draw_rect(box, Color(0.75, 0.61, 0.42, slide), false, 1.5 * unit, true)
		for row: int in range(2):
			var start := pos + Vector2(12, 19 + row * 21) * unit
			draw_line(start, start + Vector2(105 - row * 25, 0) * unit, Color(0.75, 0.82, 0.88, slide * 0.7), 2.0 * unit, true)
	elif style in [2, 3] and show_reference:
		# Mock gem lifts from a slot or settles onto one; no inventory action.
		var lift := (1.0 - pow(1.0 - t, 3.0))
		var y := -55.0 * lift if style == 2 else -55.0 * (1.0 - lift)
		var p := center + Vector2(0, y) * unit
		var r := (13.0 + 3.0 * sin(PI * t)) * unit
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p - Vector2(r, 0)]), Color(0.45, 0.82, 1.0, 0.9))
	if elapsed >= DURATION:
		return
	var motes := PackedFloat32Array()
	if _native:
		motes = _native.call("sample_ui_motes", t, style + 6, COUNT)
	if motes.size() != COUNT * 4:
		motes = _fallback(t)
	UIDetails.draw_accents(self, _native, t, style + 6, center, unit)
	for i: int in range(COUNT):
		var j := 4 * i
		var p := center + Vector2(motes[j] * 130.0, motes[j + 1] * 100.0) * unit
		var r := 2.5 * unit * motes[j + 3]
		var color := Color(1.0, 0.5, 0.4, motes[j + 2] * 0.65) if style == 0 else Color(0.7, 0.9, 1.0, motes[j + 2] * 0.8)
		draw_line(p - Vector2(r, 0), p + Vector2(r, 0), color, 1.5 * unit, true)
		draw_line(p - Vector2(0, r), p + Vector2(0, r), color, 1.5 * unit, true)

func _fallback(t: float) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for i: int in range(COUNT):
		var seed := float(i) / float(COUNT)
		var angle := seed * TAU
		var p := Vector2.ZERO
		if style == 0:
			p = Vector2(cos(angle) * 0.55 + sin(t * 24.0) * 0.08 * (1.0 - t), sin(angle) * 0.32)
		elif style == 1:
			p = Vector2((seed - 0.5) * 1.2, 0.35 - t * 0.4 + sin(angle) * 0.05)
		elif style == 2:
			var r := 0.55 * (1.0 - t)
			p = Vector2(cos(angle) * r, sin(angle) * r * 0.6 - t * 0.45)
		else:
			var r := 0.15 + t * 0.6
			p = Vector2(cos(angle) * r, sin(angle) * r * 0.5 + t * 0.2)
		result.append_array(PackedFloat32Array([p.x, p.y, maxf(0.0, sin(PI * t)), 0.7 + float(i % 3) * 0.2]))
	return result
