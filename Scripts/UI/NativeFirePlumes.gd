extends Control
## Prototype for the VFX lab. C calculates the plume rectangles when the
## optional extension supports it. Godot draws original fire art additively;
## this is not yet the game's Fight transition.
const FLAME = preload("res://Assets/VFX/Campaign/fire_plume_source.png")
const ADDITIVE = preload("res://Scripts/Shaders/VFXAdditive.gdshader")
const COUNT := 15
var force_fallback := false
var intensity := 0.85
var _native: RefCounted
var _elapsed := 0.0
var _redraw := 0.0
var backend := "GDScript fallback"

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	var mat := ShaderMaterial.new()
	mat.shader = ADDITIVE
	material = mat
	if not force_fallback and ClassDB.class_exists("NemsisCampaignFX"):
		var candidate := ClassDB.instantiate("NemsisCampaignFX") as RefCounted
		if candidate and candidate.has_method("sample_fire_plumes"):
			_native = candidate
	queue_redraw()

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_elapsed = fposmod(_elapsed + maxf(delta, 0.0), 600.0)
	_redraw += maxf(delta, 0.0)
	if _redraw >= 1.0 / 30.0:
		_redraw = fmod(_redraw, 1.0 / 30.0)
		queue_redraw()

func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0 or size.x > 16384.0 or size.y > 16384.0:
		return
	var power := clampf(intensity, 0.0, 1.0)
	var values := PackedFloat32Array()
	if _native:
		values = _native.call("sample_fire_plumes", size.x, size.y, _elapsed, power, COUNT)
	if values.size() == COUNT * 5:
		backend = "C/C++ native sampler"
	else:
		values = _fallback(_elapsed, power)
		backend = "GDScript fallback"
	for i in range(COUNT):
		var j := i * 5
		var rect := Rect2(values[j], values[j + 1], values[j + 2], values[j + 3])
		draw_texture_rect(FLAME, rect, false, Color(1.0, 1.0, 1.0, values[j + 4]))

func _fallback(phase: float, power: float) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	result.resize(COUNT * 5)
	for i in range(COUNT):
		var lane := (float(i) + 0.5) / float(COUNT)
		var life := fposmod(float(i) * 0.371 + phase * (0.20 + float(i % 5) * 0.017), 1.0)
		var width := size.x * (0.16 + float(i % 4) * 0.018)
		var height := size.y * (0.56 + float(i % 5) * 0.045)
		var j := i * 5
		result[j] = size.x * lane + sin(phase * 0.9 + float(i) * 1.7) * size.x * 0.014 - width * 0.5
		result[j + 1] = size.y * (0.83 - life * 0.27) - height * 0.5
		result[j + 2] = width
		result[j + 3] = height
		result[j + 4] = sin(life * PI) * power * (0.45 + float(i % 4) * 0.10)
	return result
