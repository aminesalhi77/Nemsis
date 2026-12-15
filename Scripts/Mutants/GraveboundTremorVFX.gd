extends Node2D
## Gravebound Tombstone Tremor only: a presentation node, never a damage source.
const TremorSpirits = preload("res://Scripts/Mutants/GraveboundTremorSpirits.gd")
const TremorTerrain = preload("res://Scripts/Mutants/GraveboundTremorTerrain.gd")
const RitualShader: Shader = preload("res://Assets/VFX/Shaders/GraveboundTremorRitual.gdshader")
const TremorShader: Shader = preload("res://Assets/VFX/Shaders/GraveboundTombstoneTremor.gdshader")
var _native: RefCounted
var _root: Node2D
var _field: ColorRect
var _terrain: Node2D
var _spirits: Node2D
var _gathering: ColorRect
var _contact: ColorRect
var _mobile := false

func initialize() -> bool:
	if not ClassDB.class_exists("NemsisGraveboundTremor") or not ClassDB.can_instantiate("NemsisGraveboundTremor") or not ClassDB.class_has_method("NemsisGraveboundTremor", "sample") or not ClassDB.class_has_method("NemsisGraveboundTremor", "sample_terrain") or not ClassDB.class_has_method("NemsisGraveboundTremor", "sample_spirits"):
		push_error("Tombstone Tremor requires the updated native library. Rebuild and restart Godot.")
		return false
	_native = ClassDB.instantiate("NemsisGraveboundTremor") as RefCounted
	if not is_instance_valid(_native):
		return false
	_mobile = OS.has_feature("mobile")
	_root = Node2D.new()
	_root.name = "GroundWave"
	add_child(_root)
	_field = ColorRect.new()
	_field.name = "TombstoneField"
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = TremorShader
	_field.material = mat
	_root.add_child(_field)
	_terrain = TremorTerrain.new()
	_terrain.name = "RisingMarkers"
	_root.add_child(_terrain)
	_terrain.call("configure", _mobile)
	_spirits = TremorSpirits.new()
	_spirits.name = "SpectralWisps"
	_root.add_child(_spirits)
	_spirits.call("configure", _mobile)
	_gathering = _make_ritual_field("GatheringRitual", 0.0)
	_contact = _make_ritual_field("ContactRitual", 1.0)
	hide()
	return true

func _make_ritual_field(label: String, mode: float) -> ColorRect:
	var field := ColorRect.new()
	field.name = label
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = RitualShader
	material.set_shader_parameter("mode", mode)
	material.set_shader_parameter("detail_level", 0.0 if _mobile else 1.0)
	field.material = material
	_root.add_child(field)
	return field

func _sample_ritual_field(field: ColorRect, center: Vector2, side: float, seconds: float, intensity: float, aftermath: float) -> void:
	field.visible = intensity > 0.001 or aftermath > 0.001
	if not field.visible:
		return
	field.size = Vector2.ONE * side
	field.position = center - field.size * 0.5
	var material := field.material as ShaderMaterial
	material.set_shader_parameter("elapsed", seconds)
	material.set_shader_parameter("intensity", clampf(intensity, 0.0, 1.0))
	material.set_shader_parameter("aftermath", clampf(aftermath, 0.0, 1.0))

func sample(seconds: float, spec: Dictionary, source: Vector2, target: Vector2, unit: float, enabled: bool) -> void:
	hide()
	if not enabled or not is_instance_valid(_native) or not is_instance_valid(_field):
		return
	var fps := float(spec.get("fps", 0.0))
	if not is_finite(seconds) or not is_finite(fps) or fps <= 0.0 or not is_finite(unit):
		return
	var phases: Variant = _native.call("sample", seconds * fps, float(spec.get("release", -1.0)), float(spec.get("impact", -1.0)), float(spec.get("frames", -1.0)))
	if not phases is PackedFloat32Array or phases.size() != 5:
		return
	for value: float in phases:
		if not is_finite(value):
			return
	if phases[0] <= 0.001 and phases[2] <= 0.001 and phases[3] <= 0.001 and phases[4] <= 0.001:
		return
	var delta := target - source
	var distance := delta.length()
	if not is_finite(distance) or distance < 1.0 or distance > 3000.0:
		return
	unit = clampf(unit, 0.2, 4.0)
	var padding := 100.0 * unit
	var height := (210.0 if _mobile else 250.0) * unit
	var width := distance + padding * 2.0
	_root.position = source
	_root.rotation = delta.angle()
	_root.scale = Vector2(1.0, -1.0 if delta.x < 0.0 else 1.0)
	_field.position = Vector2(-padding, -height * 0.70)
	_field.size = Vector2(width, height)
	_sample_ritual_field(_gathering, Vector2.ZERO, 220.0 * unit, seconds, phases[0], 0.0)
	# Aftermath is gated by the real contact frame, never the earlier wave dust.
	var impact_frame := float(spec.get("impact", -1.0))
	var contact_aftermath: float = phases[4] if seconds * fps >= impact_frame else 0.0
	_sample_ritual_field(_contact, Vector2(distance, 0.0), 280.0 * unit, seconds, phases[3], contact_aftermath)
	var objects: Variant = _native.call("sample_terrain", seconds * fps, float(spec.get("release", -1.0)), float(spec.get("impact", -1.0)), float(spec.get("frames", -1.0)), distance / unit)
	if objects is PackedFloat32Array:
		_terrain.call("sample", objects, unit)
	else:
		_terrain.call("clear")
	var spirits: Variant = _native.call("sample_spirits", seconds * fps, float(spec.get("release", -1.0)), float(spec.get("impact", -1.0)), float(spec.get("frames", -1.0)), distance / unit)
	if spirits is PackedFloat32Array:
		_spirits.call("sample", spirits, unit)
	else:
		_spirits.call("clear")
	var mat := _field.material as ShaderMaterial
	mat.set_shader_parameter("elapsed", seconds)
	mat.set_shader_parameter("source_u", padding / width)
	mat.set_shader_parameter("target_u", (padding + distance) / width)
	mat.set_shader_parameter("aspect_ratio", width / height)
	mat.set_shader_parameter("gathering", clampf(phases[0], 0.0, 1.0))
	mat.set_shader_parameter("reach", clampf(phases[1], 0.0, 1.0))
	mat.set_shader_parameter("wave", clampf(phases[2], 0.0, 1.0))
	mat.set_shader_parameter("contact", clampf(phases[3], 0.0, 1.0))
	mat.set_shader_parameter("dust", clampf(phases[4], 0.0, 1.0))
	mat.set_shader_parameter("detail_level", 0.0 if _mobile else 1.0)
	show()
