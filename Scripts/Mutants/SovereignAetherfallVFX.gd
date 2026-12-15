extends Node2D
## Aetherfall-specific presentation; sampled on the existing director clock.
const ShaderEffect: Shader = preload("res://Assets/VFX/Shaders/SovereignAetherfall.gdshader")
var _native: RefCounted
var _seal: ColorRect
var _sword: ColorRect
var _landing: ColorRect
var _mobile := false

func initialize() -> bool:
	if not ClassDB.class_exists("NemsisSovereignAetherfall") or not ClassDB.can_instantiate("NemsisSovereignAetherfall") or not ClassDB.class_has_method("NemsisSovereignAetherfall", "sample"):
		push_error("Aetherfall requires the updated native library. Rebuild and restart Godot.")
		return false
	_native = ClassDB.instantiate("NemsisSovereignAetherfall") as RefCounted
	if not is_instance_valid(_native):
		return false
	_mobile = OS.has_feature("mobile")
	_seal = _make_field("LaunchSeal", 0.0)
	_sword = _make_field("SwordEnergy", 1.0)
	_landing = _make_field("Landing", 2.0)
	hide()
	return true

func _make_field(label: String, mode: float) -> ColorRect:
	var field := ColorRect.new()
	field.name = label
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = ShaderEffect
	mat.set_shader_parameter("mode", mode)
	mat.set_shader_parameter("detail_level", 0.0 if _mobile else 1.0)
	field.material = mat
	add_child(field)
	return field

func _update_field(field: ColorRect, center: Vector2, side: float, seconds: float, strength: float, flight: float, motes: float) -> void:
	field.visible = strength > 0.001 or flight > 0.001 or motes > 0.001
	if not field.visible:
		return
	field.size = Vector2.ONE * side
	field.position = center - Vector2.ONE * side * 0.5
	var mat := field.material as ShaderMaterial
	mat.set_shader_parameter("elapsed", seconds)
	mat.set_shader_parameter("strength", clampf(strength, 0.0, 1.0))
	mat.set_shader_parameter("flight", clampf(flight, 0.0, 1.0))
	mat.set_shader_parameter("motes", clampf(motes, 0.0, 1.0))

func sample(seconds: float, spec: Dictionary, origin: Vector2, target_ground: Vector2, tip: Vector2, unit: float, enabled: bool) -> void:
	hide()
	if not enabled or not is_instance_valid(_native) or not is_instance_valid(_seal):
		return
	var fps := float(spec.get("fps", 0.0))
	if not is_finite(seconds) or not is_finite(fps) or fps <= 0.0:
		return
	var phases: Variant = _native.call("sample", seconds * fps, float(spec.get("travel_start", -1.0)), float(spec.get("apex", -1.0)), float(spec.get("impact", -1.0)), float(spec.get("frames", -1.0)))
	if not phases is PackedFloat32Array or phases.size() != 5:
		return
	for value: float in phases:
		if not is_finite(value):
			return
	if not is_finite(origin.x) or not is_finite(origin.y) or not is_finite(target_ground.x) or not is_finite(target_ground.y) or not is_finite(tip.x) or not is_finite(tip.y) or not is_finite(unit):
		return
	unit = clampf(unit, 0.2, 4.0)
	_update_field(_seal, origin, 225.0 * unit, seconds, maxf(phases[0] * 0.5, phases[1]), 0.0, 0.0)
	_update_field(_sword, tip, 170.0 * unit, seconds, phases[0], phases[2], 0.0)
	_update_field(_landing, target_ground, 320.0 * unit, seconds, phases[3], 0.0, phases[4])
	show()
