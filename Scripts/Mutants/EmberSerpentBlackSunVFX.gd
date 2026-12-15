extends Node2D
## Dedicated detached Black Sun, sampled by the director; no damage or physics.
const BlackSunShader: Shader = preload("res://Assets/VFX/Shaders/EmberSerpentBlackSun.gdshader")
var _native: RefCounted
var _orb: ColorRect
var _impact: ColorRect
var _mobile := false

func initialize() -> bool:
	if not ClassDB.class_exists("NemsisSerpentBlackSun") or not ClassDB.can_instantiate("NemsisSerpentBlackSun") or not ClassDB.class_has_method("NemsisSerpentBlackSun", "sample"):
		push_error("Black Sun requires the updated native library. Rebuild and restart Godot.")
		return false
	_native = ClassDB.instantiate("NemsisSerpentBlackSun") as RefCounted
	if not is_instance_valid(_native):
		return false
	_mobile = OS.has_feature("mobile")
	_orb = _make_field("EclipseOrb", 0.0)
	_impact = _make_field("ContactCorona", 1.0)
	hide()
	return true

func _make_field(label: String, mode: float) -> ColorRect:
	var field := ColorRect.new()
	field.name = label
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = BlackSunShader
	mat.set_shader_parameter("mode", mode)
	mat.set_shader_parameter("detail_level", 0.0 if _mobile else 1.0)
	field.material = mat
	add_child(field)
	return field

func _update_field(field: ColorRect, center: Vector2, side: float, seconds: float, intensity: float, embers: float) -> void:
	field.visible = intensity > 0.001 or embers > 0.001
	if not field.visible:
		return
	field.size = Vector2.ONE * side
	field.position = center - Vector2.ONE * side * 0.5
	var mat := field.material as ShaderMaterial
	mat.set_shader_parameter("elapsed", seconds)
	mat.set_shader_parameter("intensity", clampf(intensity, 0.0, 1.0))
	mat.set_shader_parameter("embers", clampf(embers, 0.0, 1.0))

func sample(seconds: float, spec: Dictionary, moving_mouth: Vector2, release_mouth: Vector2, target: Vector2, unit: float, enabled: bool) -> void:
	hide()
	if not enabled or not is_instance_valid(_native) or not is_instance_valid(_orb):
		return
	var fps := float(spec.get("fps", 0.0))
	var release := float(spec.get("release", -1.0))
	if not is_finite(seconds) or not is_finite(fps) or fps <= 0.0 or not is_finite(unit):
		return
	var phases: Variant = _native.call("sample", seconds * fps, release, float(spec.get("impact", -1.0)), float(spec.get("frames", -1.0)))
	if not phases is PackedFloat32Array or phases.size() != 5:
		return
	for value: float in phases:
		if not is_finite(value):
			return
	if not is_finite(moving_mouth.x) or not is_finite(moving_mouth.y) or not is_finite(release_mouth.x) or not is_finite(release_mouth.y) or not is_finite(target.x) or not is_finite(target.y):
		return
	if release_mouth.distance_to(target) > 3000.0:
		return
	unit = clampf(unit, 0.2, 4.0)
	var point := moving_mouth if seconds * fps < release else release_mouth.lerp(target, clampf(phases[1], 0.0, 1.0))
	var orb_side := (160.0 + 95.0 * clampf(phases[0], 0.0, 1.0)) * unit
	_update_field(_orb, point, orb_side, seconds, phases[2], 0.0)
	_update_field(_impact, target, 320.0 * unit, seconds, phases[3], phases[4])
	show()
