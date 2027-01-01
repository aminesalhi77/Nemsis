extends Node2D
## Visual-only low-opacity bubbles descend into each pad during a real job.
## Must remain hidden while previewing or while no live breeding state exists.
const PAD_CENTERS := {
	1: [Vector2(500, 310), Vector2(900, 430)],
	2: [Vector2(490, 405), Vector2(922, 405)],
	3: [Vector2(426, 407), Vector2(979, 407)],
}
# Preview mode is isolated from world state and is used only by the VFX lab.
var preview_mode := false
var preview_size := Vector2(700, 420)
var force_fallback := false
var _elapsed := 0.0
var _redraw_elapsed := 0.0
var _native_fx: RefCounted

func _ready() -> void:
	if not force_fallback and ClassDB.class_exists("NemsisCampaignFX"):
		var candidate := ClassDB.instantiate("NemsisCampaignFX") as RefCounted
		if candidate and candidate.has_method("sample_embers"):
			_native_fx = candidate

@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if preview_mode:
		if is_visible_in_tree():
			_elapsed += maxf(delta, 0.0)
			_redraw_elapsed += maxf(delta, 0.0)
			if _redraw_elapsed >= 0.05:
				_redraw_elapsed = fmod(_redraw_elapsed, 0.05)
				queue_redraw()
		return
	if not _sprite or not _building:
		visible = false
		return
	visible = not _building.is_ghost and PAD_CENTERS.has(_building.current_level) and _building.has_method("is_breeding_active") and bool(_building.call("is_breeding_active"))
	if not visible or not is_visible_in_tree() or not _sprite.texture:
		return
	var mirrored: float = -1.0 if _sprite.flip_h else 1.0
	var origin: Vector2 = _sprite.offset - Vector2(_sprite.texture.get_size()) * 0.5
	position = Vector2(origin.x * mirrored, origin.y)
	scale = Vector2(mirrored, 1.0)
	_elapsed += delta
	_redraw_elapsed += delta
	if _redraw_elapsed >= 0.05:
		_redraw_elapsed = fmod(_redraw_elapsed, 0.05)
		queue_redraw()

func _draw() -> void:
	if not visible:
		return
	var pads: Array = []
	if preview_mode:
		pads = [Vector2(preview_size.x * 0.3, preview_size.y * 0.8), Vector2(preview_size.x * 0.7, preview_size.y * 0.8)]
	else:
		if not _building or _building.is_ghost or not PAD_CENTERS.has(_building.current_level):
			return
		pads = PAD_CENTERS[_building.current_level]
	for side in range(pads.size()):
		var center: Vector2 = pads[side]
		var pulse := 0.5 + 0.5 * sin(_elapsed * 1.7 + float(side))
		# A low, elliptical receiver glow remains under the animated bubbles.
		draw_set_transform(center, 0.0, Vector2(1.0, 0.32))
		for layer in range(3, 0, -1):
			draw_circle(Vector2.ZERO, 36.0 + float(layer) * 10.0, Color(0.18, 1.0, 0.43, 0.018 + pulse * 0.009))
		draw_arc(Vector2.ZERO, 36.0 + pulse * 6.0, 0.0, TAU, 40, Color(0.48, 1.0, 0.65, 0.32), 2.5, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var points := PackedFloat32Array()
		var phase := _elapsed * 20.0 + float(side) * 3.0
		if _native_fx:
			points = _native_fx.call("sample_embers", 100.0, 200.0, phase, 0.9, 10)
		if points.size() != 40:
			points = _sample_fallback(phase)
		for i in range(10):
			var p := center + Vector2(points[i * 4] - 50.0, -points[i * 4 + 1])
			var alpha := clampf(points[i * 4 + 2] * 1.4, 0.0, 0.75)
			var radius := points[i * 4 + 3] * 8.0
			draw_circle(p, radius * 1.5, Color(0.14, 1.0, 0.40, alpha * 0.10))
			draw_circle(p, radius, Color(0.18, 0.95, 0.46, alpha * 0.20))
			draw_arc(p, radius, 0.0, TAU, 24, Color(0.55, 1.0, 0.72, alpha * 0.8), 2.2, true)
			draw_circle(p + Vector2(-radius * 0.3, -radius * 0.32), radius * 0.17, Color(0.9, 1.0, 0.92, alpha))

func _sample_fallback(phase: float) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	result.resize(40)
	for i in range(10):
		var seed := fposmod(float(i * 157 + 31), 991.0) / 991.0
		var progress := fposmod(float(i) * 0.193 + phase * (0.025 + float(i % 5) * 0.006), 1.0)
		result[i * 4] = 100.0 * (0.04 + seed * 0.92) + sin(phase * 0.75 + float(i)) * 0.9
		result[i * 4 + 1] = 200.0 * (0.97 - progress * 0.9)
		result[i * 4 + 2] = sin(progress * PI) * 0.9 * 0.60
		result[i * 4 + 3] = 0.9 + float(i % 3) * 0.45
	return result
