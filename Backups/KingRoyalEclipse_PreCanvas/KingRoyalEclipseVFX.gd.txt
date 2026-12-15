extends Node2D
## Dedicated Skeleton King / attack_umbra Royal Eclipse presentation.
## Cosmetic only: no hits, colliders, rewards, saves or damage.
const EclipseShader: Shader = preload("res://Assets/VFX/Shaders/KingRoyalEclipse.gdshader")
const STREAM_COUNT := 36
const SHARD_COUNT := 24
const MOTE_COUNT := 40
const SHARD_SHAPE := [Vector2(-1.0, -0.35), Vector2(0.9, -0.2), Vector2(0.35, 0.55), Vector2(-0.7, 0.3)]

var _native: RefCounted
var _axis: Node2D
var _canvas: Node2D
var _field: ColorRect
var _seal_root: Node2D
var _seal: ColorRect
var _mobile := false
var _unit := 1.0
var _phase := PackedFloat32Array()
var _stream := PackedFloat32Array()
var _shards := PackedFloat32Array()
var _motes := PackedFloat32Array()

func initialize() -> bool:
	if not ClassDB.class_exists("NemsisKingRoyalEclipse") or not ClassDB.can_instantiate("NemsisKingRoyalEclipse"):
		push_error("Royal Eclipse requires the updated native library. Rebuild and restart Godot.")
		return false
	for method: String in ["sample", "sample_stream", "sample_shards", "sample_motes"]:
		if not ClassDB.class_has_method("NemsisKingRoyalEclipse", method):
			push_error("Royal Eclipse native library is missing %s. Rebuild and restart Godot." % method)
			return false
	_native = ClassDB.instantiate("NemsisKingRoyalEclipse") as RefCounted
	if not is_instance_valid(_native):
		return false
	_mobile = OS.has_feature("mobile")
	_axis = Node2D.new()
	_axis.name = "EclipseAxis"
	add_child(_axis)
	_field = ColorRect.new()
	_field.name = "EclipseField"
	_field.color = Color(0.0, 0.0, 0.0, 0.0)
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var field_material := ShaderMaterial.new()
	field_material.shader = EclipseShader
	_field.material = field_material
	_axis.add_child(_field)
	_canvas = Node2D.new()
	_canvas.name = "EclipseStream"
	_canvas.draw.connect(_draw_axis)
	_axis.add_child(_canvas)
	_seal_root = Node2D.new()
	_seal_root.name = "EclipseSeal"
	add_child(_seal_root)
	_seal = ColorRect.new()
	_seal.name = "CrackedSeal"
	_seal.color = Color(0.0, 0.0, 0.0, 0.0)
	_seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var seal_material := ShaderMaterial.new()
	seal_material.shader = EclipseShader
	seal_material.set_shader_parameter("draw_seal", true)
	_seal.material = seal_material
	_seal_root.add_child(_seal)
	hide()
	return true

func sample(seconds: float, spec: Dictionary, source: Vector2, target: Vector2, feet: Vector2, unit: float, enabled: bool) -> void:
	hide()
	if not enabled or not is_instance_valid(_native) or not is_instance_valid(_field) or not is_instance_valid(_seal):
		return
	var fps := float(spec.get("fps", 0.0))
	if not is_finite(seconds) or not is_finite(fps) or fps <= 0.0 or not is_finite(unit):
		return
	var release := float(spec.get("release", -1.0))
	var impact := float(spec.get("impact", -1.0))
	var sustain := float(spec.get("sustain_end", -1.0))
	var end := float(spec.get("frames", -1.0))
	var frame := seconds * fps
	var phase: Variant = _native.call("sample", frame, fps, release, impact, sustain, end)
	if not phase is PackedFloat32Array or phase.size() != 7:
		return
	for value: float in phase:
		if not is_finite(value):
			return
	if phase[5] >= 0.999:
		return
	var delta := target - source
	var distance := delta.length()
	if not is_finite(distance) or distance < 1.0 or distance > 3000.0:
		return
	_unit = clampf(unit, 0.2, 4.0)
	var distance_units := distance / _unit
	_phase = phase
	_stream = _native.call("sample_stream", frame, fps, release, impact, sustain, end, distance_units)
	_shards = _native.call("sample_shards", frame, fps, release, impact, sustain, end, distance_units)
	_motes = _native.call("sample_motes", frame, fps, release, impact, sustain, end, distance_units)
	if not _stream is PackedFloat32Array or _stream.size() != STREAM_COUNT * 4:
		return
	if not _shards is PackedFloat32Array or _shards.size() != SHARD_COUNT * 5:
		return
	if not _motes is PackedFloat32Array or _motes.size() != MOTE_COUNT * 4:
		return
	# Axis space: staff at the origin, torso on +x. Mirrored like Gravebound Grasp.
	var padding := 120.0 * _unit
	var height := (200.0 if _mobile else 260.0) * _unit
	var width := distance + padding * 2.0
	_axis.position = source
	_axis.rotation = delta.angle()
	_axis.scale = Vector2(1.0, -1.0 if delta.x < 0.0 else 1.0)
	_field.position = Vector2(-padding, -height * 0.5)
	_field.size = Vector2(width, height)
	var field_mat := _field.material as ShaderMaterial
	field_mat.set_shader_parameter("elapsed", seconds)
	field_mat.set_shader_parameter("source_u", padding / width)
	field_mat.set_shader_parameter("target_u", (padding + distance) / width)
	field_mat.set_shader_parameter("aspect_ratio", width / height)
	field_mat.set_shader_parameter("charge", clampf(phase[0], 0.0, 1.0))
	field_mat.set_shader_parameter("reach", clampf(phase[2], 0.0, 1.0))
	field_mat.set_shader_parameter("body", clampf(phase[4], 0.0, 1.0))
	field_mat.set_shader_parameter("contact", clampf(phase[3], 0.0, 1.0))
	field_mat.set_shader_parameter("pulse", clampf(phase[6], 0.0, 1.0))
	field_mat.set_shader_parameter("fade", clampf(phase[5], 0.0, 1.0))
	field_mat.set_shader_parameter("detail_level", 0.0 if _mobile else 1.0)
	# The seal stays upright at the feet anchor rather than following the stream.
	_seal_root.position = feet
	var seal_w := 300.0 * _unit
	var seal_h := 140.0 * _unit
	_seal.position = Vector2(-seal_w * 0.5, -seal_h * 0.5)
	_seal.size = Vector2(seal_w, seal_h)
	var seal_mat := _seal.material as ShaderMaterial
	seal_mat.set_shader_parameter("elapsed", seconds)
	seal_mat.set_shader_parameter("aspect_ratio", seal_w / seal_h)
	seal_mat.set_shader_parameter("seal", clampf(phase[1], 0.0, 1.0))
	seal_mat.set_shader_parameter("fade", clampf(phase[5], 0.0, 1.0))
	seal_mat.set_shader_parameter("detail_level", 0.0 if _mobile else 1.0)
	_canvas.queue_redraw()
	show()

# Draws the stream, shards and motes in axis space, converted from units to pixels.
func _draw_axis() -> void:
	var canvas := _canvas
	var u := _unit
	_draw_stream_ribbon(true)
	_draw_stream_ribbon(false)
	for i in range(SHARD_COUNT):
		var k := i * 5
		var shard_alpha := _shards[k + 4]
		if shard_alpha <= 0.01:
			continue
		var center := Vector2(_shards[k], _shards[k + 1]) * u
		var size := _shards[k + 3] * u
		var angle := _shards[k + 2]
		var outline := PackedVector2Array()
		for corner: Vector2 in SHARD_SHAPE:
			outline.append(center + corner.rotated(angle) * size)
		canvas.draw_colored_polygon(outline, Color(0.5, 0.3, 0.92, shard_alpha * 0.85))
		outline.append(outline[0])
		canvas.draw_polyline(outline, Color(0.9, 0.86, 1.0, shard_alpha * 0.6), maxf(1.0 * u, 0.6))
	for i in range(MOTE_COUNT):
		if _mobile and i % 2 == 1:
			continue
		var k := i * 4
		var mote_alpha := _motes[k + 2]
		if mote_alpha <= 0.01:
			continue
		canvas.draw_circle(Vector2(_motes[k], _motes[k + 1]) * u, _motes[k + 3] * u, Color(0.8, 0.7, 1.0, mote_alpha))

# A continuous tapered ribbon along the stream. Segment-by-segment lines left
# blocky joints and hard square ends, so the path is one polygon with a
# per-vertex color fade plus round joints where the core meets the glow.
func _draw_stream_ribbon(glow: bool) -> void:
	var canvas := _canvas
	var u := _unit
	var count := _stream.size() / 4
	if count < 2:
		return
	var centers := PackedVector2Array()
	var halves := PackedFloat32Array()
	var alphas := PackedFloat32Array()
	for i in range(count):
		var k := i * 4
		centers.append(Vector2(_stream[k], _stream[k + 1]) * u)
		halves.append(maxf(_stream[k + 2] * u * (3.4 if glow else 1.0) * 0.5, 0.3))
		alphas.append(_stream[k + 3] * (0.35 if glow else 0.9))
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var left_colors := PackedColorArray()
	var right_colors := PackedColorArray()
	var tint := Color(0.42, 0.18, 0.9) if glow else Color(0.84, 0.78, 1.0)
	for i in range(count):
		var prev: Vector2 = centers[maxi(i - 1, 0)]
		var nxt: Vector2 = centers[mini(i + 1, count - 1)]
		var tangent := nxt - prev
		if tangent.length_squared() < 0.0001:
			tangent = Vector2.RIGHT
		var normal := tangent.normalized().orthogonal()
		left.append(centers[i] + normal * halves[i])
		right.append(centers[i] - normal * halves[i])
		left_colors.append(Color(tint.r, tint.g, tint.b, alphas[i]))
		right_colors.append(Color(tint.r, tint.g, tint.b, alphas[i]))
	var polygon := PackedVector2Array()
	var colors := PackedColorArray()
	for i in range(count):
		polygon.append(left[i])
		colors.append(left_colors[i])
	for i in range(count - 1, -1, -1):
		polygon.append(right[i])
		colors.append(right_colors[i])
	canvas.draw_polygon(polygon, colors)
	if not glow and not _mobile:
		for i in range(count):
			if alphas[i] > 0.01:
				canvas.draw_circle(centers[i], halves[i], Color(tint.r, tint.g, tint.b, alphas[i]))
