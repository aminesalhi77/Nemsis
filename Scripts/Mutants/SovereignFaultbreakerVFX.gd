extends Node2D
## Dedicated presentation for Crystalline Sovereign / attack_terra only.
## The director supplies absolute time and real sockets; this node owns no hits.
const FaultFragments = preload("res://Scripts/Mutants/SovereignFaultbreakerFragments.gd")
const FaultShader: Shader = preload("res://Assets/VFX/Shaders/SovereignFaultbreaker.gdshader")
var _native: RefCounted
var _ground_root: Node2D
var _ground: ColorRect
var _fragments: Node2D
var _charge: ColorRect
var _mobile := false

func initialize() -> bool:
	if not ClassDB.class_exists("NemsisSovereignFaultbreaker") or not ClassDB.can_instantiate("NemsisSovereignFaultbreaker") or not ClassDB.class_has_method("NemsisSovereignFaultbreaker", "sample") or not ClassDB.class_has_method("NemsisSovereignFaultbreaker", "sample_fragments"):
		push_error("Faultbreaker requires the updated native library. Rebuild and restart Godot.")
		return false
	_native = ClassDB.instantiate("NemsisSovereignFaultbreaker") as RefCounted
	if not is_instance_valid(_native):
		return false
	_mobile = OS.has_feature("mobile")
	_ground_root = Node2D.new()
	_ground_root.name = "GroundWave"
	add_child(_ground_root)
	_ground = _make_field(_ground_root, "FractureField", 0.0)
	_fragments = FaultFragments.new()
	_fragments.name = "FacetedFragments"
	_ground_root.add_child(_fragments)
	_fragments.call("configure", _mobile)
	_charge = _make_field(self, "BladeCharge", 1.0)
	hide()
	return true

func _make_field(parent: Node, label: String, mode: float) -> ColorRect:
	var field := ColorRect.new()
	field.name = label
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = FaultShader
	material.set_shader_parameter("mode", mode)
	field.material = material
	parent.add_child(field)
	return field

func sample(seconds: float, spec: Dictionary, source: Vector2, target: Vector2, sword_tip: Vector2, unit: float, enabled: bool) -> void:
	hide()
	if not enabled or not is_instance_valid(_native) or not is_instance_valid(_ground):
		return
	var fps := float(spec.get("fps", 0.0))
	if not is_finite(seconds) or not is_finite(fps) or fps <= 0.0:
		return
	var phases: Variant = _native.call("sample", seconds * fps, float(spec.get("release", -1.0)), float(spec.get("impact", -1.0)), float(spec.get("frames", -1.0)))
	if not phases is PackedFloat32Array or phases.size() != 6:
		return
	for value: float in phases:
		if not is_finite(value):
			return
	if phases[0] <= 0.001 and phases[1] <= 0.001 and phases[3] <= 0.001 and phases[4] <= 0.001 and phases[5] <= 0.001:
		return
	var delta := target - source
	var distance := delta.length()
	if not is_finite(distance) or distance < 1.0 or distance > 3000.0 or not is_finite(sword_tip.x) or not is_finite(sword_tip.y):
		return
	unit = clampf(unit, 0.2, 4.0)
	var padding := 100.0 * unit
	var height := (200.0 if _mobile else 250.0) * unit
	var width := distance + padding * 2.0
	_ground_root.position = source
	_ground_root.rotation = delta.angle()
	# Keep upward-growing crystals above the ground when traveling left.
	_ground_root.scale = Vector2(1.0, -1.0 if delta.x < 0.0 else 1.0)
	_ground.position = Vector2(-padding, -height * 0.64)
	_ground.size = Vector2(width, height)
	var packet: Variant = _native.call("sample_fragments", seconds * fps, float(spec.get("release", -1.0)), float(spec.get("impact", -1.0)), float(spec.get("frames", -1.0)), distance / unit)
	if packet is PackedFloat32Array:
		_fragments.call("sample", packet, unit)
	else:
		_fragments.call("clear")
	var gm := _ground.material as ShaderMaterial
	gm.set_shader_parameter("elapsed", seconds)
	gm.set_shader_parameter("source_u", padding / width)
	gm.set_shader_parameter("target_u", (padding + distance) / width)
	gm.set_shader_parameter("aspect_ratio", width / height)
	gm.set_shader_parameter("origin", clampf(phases[1], 0.0, 1.0))
	gm.set_shader_parameter("reach", clampf(phases[2], 0.0, 1.0))
	gm.set_shader_parameter("fissure", clampf(phases[3], 0.0, 1.0))
	gm.set_shader_parameter("impact", clampf(phases[4], 0.0, 1.0))
	gm.set_shader_parameter("debris", clampf(phases[5], 0.0, 1.0))
	gm.set_shader_parameter("detail_level", 0.0 if _mobile else 1.0)
	_ground.visible = phases[1] > 0.001 or phases[3] > 0.001 or phases[4] > 0.001 or phases[5] > 0.001
	var side := 145.0 * unit
	_charge.size = Vector2.ONE * side
	_charge.position = sword_tip - Vector2.ONE * side * 0.5
	var cm := _charge.material as ShaderMaterial
	cm.set_shader_parameter("elapsed", seconds)
	# Keep a brief blade glint at release, separate from the floor anchor.
	var blade_light := clampf(maxf(phases[0], phases[1] * 0.7), 0.0, 1.0)
	cm.set_shader_parameter("charge", blade_light)
	_charge.visible = blade_light > 0.001
	show()
