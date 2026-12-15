extends Node2D
## Dedicated Gravebound / attack_umbra presentation. No hits or colliders.
const GraspShader: Shader = preload("res://Assets/VFX/Shaders/GraveboundGrasp.gdshader")
const GraspHand = preload("res://Scripts/Mutants/GraveboundGraspHand.gd")
var _native: RefCounted
var _root: Node2D
var _field: ColorRect
var _hand: Node2D
var _mobile := false

func initialize() -> bool:
	if not ClassDB.class_exists("NemsisGraveboundGrasp") or not ClassDB.can_instantiate("NemsisGraveboundGrasp") or not ClassDB.class_has_method("NemsisGraveboundGrasp", "sample") or not ClassDB.class_has_method("NemsisGraveboundGrasp", "sample_hand"):
		push_error("Gravebound Grasp requires the updated native library. Rebuild and restart Godot.")
		return false
	_native = ClassDB.instantiate("NemsisGraveboundGrasp") as RefCounted
	if not is_instance_valid(_native):
		return false
	_mobile = OS.has_feature("mobile")
	_root = Node2D.new()
	_root.name = "GraspAxis"
	add_child(_root)
	_field = ColorRect.new()
	_field.name = "SpectralWake"
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = GraspShader
	_field.material = material
	_root.add_child(_field)
	_hand = GraspHand.new()
	_hand.name = "SpectralHand"
	_root.add_child(_hand)
	_hand.call("configure", _mobile)
	hide()
	return true

func sample(seconds: float, spec: Dictionary, source: Vector2, target: Vector2, unit: float, enabled: bool) -> void:
	hide()
	if not enabled or not is_instance_valid(_native) or not is_instance_valid(_field):
		return
	var fps := float(spec.get("fps", 0.0))
	if not is_finite(seconds) or not is_finite(fps) or fps <= 0.0 or not is_finite(unit):
		return
	var release := float(spec.get("release", -1.0))
	var impact := float(spec.get("impact", -1.0))
	var sustain := float(spec.get("sustain_end", -1.0))
	var end := float(spec.get("frames", -1.0))
	var phases: Variant = _native.call("sample", seconds * fps, release, impact, sustain, end)
	if not phases is PackedFloat32Array or phases.size() != 6:
		return
	for value: float in phases:
		if not is_finite(value):
			return
	if phases[0] <= 0.001 and phases[2] <= 0.001 and phases[3] <= 0.001:
		return
	var delta := target - source
	var distance := delta.length()
	if not is_finite(distance) or distance < 1.0 or distance > 3000.0:
		return
	unit = clampf(unit, 0.2, 4.0)
	var padding := 90.0 * unit
	var height := (210.0 if _mobile else 250.0) * unit
	var width := distance + padding * 2.0
	_root.position = source
	_root.rotation = delta.angle()
	_root.scale = Vector2(1.0, -1.0 if delta.x < 0.0 else 1.0)
	_field.position = Vector2(-padding, -height * 0.5)
	_field.size = Vector2(width, height)
	var hand: Variant = _native.call("sample_hand", seconds * fps, release, impact, sustain, end, distance / unit)
	if hand is PackedFloat32Array:
		_hand.call("sample", hand, unit)
	else:
		_hand.call("clear")
	var mat := _field.material as ShaderMaterial
	mat.set_shader_parameter("elapsed", seconds)
	mat.set_shader_parameter("source_u", padding / width)
	mat.set_shader_parameter("target_u", (padding + distance) / width)
	mat.set_shader_parameter("aspect_ratio", width / height)
	mat.set_shader_parameter("charge", clampf(phases[0], 0.0, 1.0))
	mat.set_shader_parameter("reach", clampf(phases[1], 0.0, 1.0))
	mat.set_shader_parameter("body", clampf(phases[2], 0.0, 1.0))
	mat.set_shader_parameter("contact", clampf(phases[3], 0.0, 1.0))
	mat.set_shader_parameter("curl", clampf(phases[4], 0.0, 1.0))
	mat.set_shader_parameter("detail_level", 0.0 if _mobile else 1.0)
	show()
