extends Control
## Tab selection and panel motion. Optional reference art stays in the lab.
## Does not navigate, open game panels, purchase anything or write saves.
const UIDetails = preload("res://Scripts/UI/VFXInteractionDetails.gd")
const COUNT := 16
const DURATION := 0.8
var style := 0 # 0 tab, 1 panel arrival, 2 panel dismissal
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
	var center := size * 0.5
	var ease := 1.0 - pow(1.0 - t, 3.0)
	if style == 0:
		# Neutral tab shapes, with a short traveling selection underline.
		if show_reference:
			for i: int in range(3):
				var position := center + Vector2((float(i) - 1.0) * 100.0 - 45.0, -22.0) * unit
				draw_rect(Rect2(position, Vector2(90, 44) * unit), Color("293449"))
				draw_rect(Rect2(position, Vector2(90, 44) * unit), Color("617080"), false, 1.5 * unit, true)
		var x := lerpf(-145.0, -45.0, ease) * unit
		draw_line(center + Vector2(x, 25.0 * unit), center + Vector2(x + 90.0 * unit, 25.0 * unit), Color(1.0, 0.72, 0.3, 1.0), 3.0 * unit, true)
	else:
		# Translate and fade the mock panel; never reparent an actual game panel.
		var visible_amount := ease if style == 1 else 1.0 - ease
		var offset := (1.0 - visible_amount) * (45.0 if style == 1 else -35.0) * unit
		var panel_center := center + Vector2(0, offset)
		var size_px := Vector2(230, 155) * unit
		var rect := Rect2(panel_center - size_px * 0.5, size_px)
		if show_reference:
			draw_rect(rect, Color(0.11, 0.15, 0.22, visible_amount * 0.95))
			draw_rect(rect, Color(0.78, 0.56, 0.3, visible_amount), false, 2.0 * unit, true)
			for row: int in range(3):
				var top := rect.position + Vector2(22, 35 + row * 32) * unit
				draw_line(top, top + Vector2(175, 0) * unit, Color(0.58, 0.68, 0.76, visible_amount * 0.35), 3.0 * unit, true)
	if elapsed >= DURATION:
		return
	var motes := PackedFloat32Array()
	if _native:
		motes = _native.call("sample_ui_motes", t, style + 3, COUNT)
	if motes.size() != COUNT * 4:
		motes = _fallback(t)
	UIDetails.draw_accents(self, _native, t, style + 3, center, unit)
	for i: int in range(COUNT):
		var j := i * 4
		var point := center + Vector2(motes[j] * 130.0, motes[j + 1] * 100.0) * unit
		var alpha := motes[j + 2] * 0.8
		var r := 3.0 * unit * motes[j + 3]
		var color := Color(1.0, 0.8, 0.45, alpha) if style == 0 else Color(0.65, 0.85, 1.0, alpha)
		draw_line(point + Vector2(-r, 0), point + Vector2(r, 0), color, 1.5 * unit, true)
		draw_line(point + Vector2(0, -r), point + Vector2(0, r), color, 1.5 * unit, true)

func _fallback(t: float) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for i: int in range(COUNT):
		var seed := float(i) / float(COUNT)
		var angle := seed * TAU
		var point := Vector2.ZERO
		if style == 0:
			point = Vector2((seed - 0.5) * 1.5 + (t - 0.5) * 0.18, 0.45 + sin(seed * PI) * 0.04)
		elif style == 1:
			var r := 1.0 - t * 0.45
			point = Vector2(cos(angle) * r * 0.85, sin(angle) * r * 0.65 - (1.0 - t) * 0.2)
		else:
			var r := 0.55 + t * 0.45
			point = Vector2(cos(angle) * r * 0.85, sin(angle) * r * 0.65 + t * t * 0.2)
		result.append_array(PackedFloat32Array([point.x, point.y, maxf(0.0, sin(PI * t)), 0.7 + float(i % 3) * 0.2]))
	return result
