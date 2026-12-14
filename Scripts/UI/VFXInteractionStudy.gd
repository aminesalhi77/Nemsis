extends Control
## UI animation studies. Optional reference art stays in the lab; no action or
## purchase is triggered by the visual.
const UIDetails = preload("res://Scripts/UI/VFXInteractionDetails.gd")
const COUNT := 12
const DURATION := 0.9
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
	var center := size * 0.5
	var t := clampf(elapsed / DURATION, 0.0, 1.0)
	var envelope := maxf(0.0, sin(PI * t))
	var press_scale := 1.0 - (0.07 * sin(PI * minf(t * 2.0, 1.0)) if style == 1 else 0.0)
	var box_size := Vector2(220, 68) * unit * press_scale
	var rect := Rect2(center - box_size * 0.5, box_size)
	if show_reference:
		draw_rect(rect, Color("30251e"))
		draw_rect(rect, Color(0.76, 0.48, 0.22, 0.9), false, 2.0 * unit, true)
		var font := get_theme_default_font()
		if font:
			var font_size := maxi(10, roundi(19.0 * unit))
			var text := "CONFIRM"
			var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
			draw_string(font, center + Vector2(-text_size.x * 0.5, text_size.y * 0.32), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("f4e3c0"))
	if elapsed >= DURATION:
		return
	var motes := PackedFloat32Array()
	if _native:
		motes = _native.call("sample_ui_motes", t, style, COUNT)
	if motes.size() != COUNT * 4:
		motes = _fallback(t)
	if style == 0:
		# A brief glint travels across the button's top edge.
		var x := rect.position.x + rect.size.x * t
		var top := rect.position.y
		draw_line(Vector2(x - 18.0 * unit, top), Vector2(x + 18.0 * unit, top), Color(1.0, 0.88, 0.5, envelope * 0.9), 3.0 * unit, true)
	elif style == 1:
		# A short inward response; no long-lived overlay.
		var inset := (1.0 - t) * 14.0 * unit
		var inner := rect.grow(-inset)
		draw_rect(inner, Color(1.0, 0.73, 0.32, envelope * 0.65), false, 2.0 * unit, true)
	else:
		# Confirmation draws a brief check and outward ring.
		var mark := center + Vector2(0, -70.0) * unit
		var color := Color(0.67, 1.0, 0.72, envelope)
		draw_line(mark + Vector2(-14, 0) * unit, mark + Vector2(-4, 10) * unit, color, 4.0 * unit, true)
		draw_line(mark + Vector2(-4, 10) * unit, mark + Vector2(16, -13) * unit, color, 4.0 * unit, true)
		draw_arc(mark, (15.0 + 35.0 * t) * unit, 0.0, TAU, 48, Color(0.45, 1.0, 0.62, envelope * 0.65), 2.0 * unit, true)
	UIDetails.draw_accents(self, _native, t, style, center, unit)
	for i: int in range(COUNT):
		var j := i * 4
		var point := center + Vector2(motes[j] * 120.0, motes[j + 1] * 100.0) * unit
		var r := 3.0 * unit * motes[j + 3]
		var tint := Color(0.65, 1.0, 0.72, motes[j + 2]) if style == 2 else Color(1.0, 0.77, 0.35, motes[j + 2])
		if style == 1:
			var direction := (point - center).normalized()
			draw_line(point - direction * r, point + direction * r, tint, 1.5 * unit, true)
		else:
			draw_line(point + Vector2(-r, 0), point + Vector2(r, 0), tint, 1.5 * unit, true)
			draw_line(point + Vector2(0, -r), point + Vector2(0, r), tint, 1.5 * unit, true)

func _fallback(t: float) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for i: int in range(COUNT):
		var angle := TAU * float(i) / float(COUNT)
		var point := Vector2.ZERO
		if style == 0:
			angle += t * 1.8
			point = Vector2(cos(angle) * 0.9, sin(angle) * 0.32)
		elif style == 1:
			var r := 1.0 - 0.65 * t
			point = Vector2(cos(angle) * r, sin(angle) * r * 0.48)
		else:
			var r := 0.2 + 0.85 * (1.0 - (1.0 - t) * (1.0 - t))
			point = Vector2(cos(angle) * r, sin(angle) * r * 0.65 - 0.15 * t * t)
		result.append_array(PackedFloat32Array([point.x, point.y, maxf(0.0, sin(PI * t)), 0.7 + float(i % 3) * 0.2]))
	return result
