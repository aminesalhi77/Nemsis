extends Node2D
## Gravebound Tombstone Tremor only: a presentation node, never a damage source.
const TremorSpirits = preload("res://Scripts/Mutants/GraveboundTremorSpirits.gd")
const TremorTerrain = preload("res://Scripts/Mutants/GraveboundTremorTerrain.gd")
const TremorShader: Shader = preload("res://Assets/VFX/Shaders/GraveboundTombstoneTremor.gdshader")
var _native: RefCounted
var _root: Node2D
var _field: ColorRect
var _terrain: Node2D
var _spirits: Node2D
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
	hide()
	return true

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
