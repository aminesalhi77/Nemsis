extends Node2D
## Dedicated Skeleton King / attack_mecha Sovereign Drive presentation.
## Cosmetic only: no hits, colliders, rewards, saves or damage.
const DriveShader: Shader = preload("res://Assets/VFX/Shaders/KingSovereignDrive.gdshader")
const LANCE_COUNT := 40
const SPARK_COUNT := 24
const EMBER_COUNT := 16
const DUST_COUNT := 12
const RING_SEGMENTS := 48
const GLOW_TINT := Color(0.62, 0.30, 0.90)
const CORE_TINT := Color(1.0, 0.84, 0.56)
const SPARK_TINT := Color(1.0, 0.86, 0.6)
const EMBER_TINT := Color(0.76, 0.5, 0.98)
const DUST_TINT := Color(0.55, 0.45, 0.35)

var _native: RefCounted
var _axis: Node2D
var _field: ColorRect
var _lance: Node2D
var _dust_root: Node2D
var _dust: Node2D
var _ring: Node2D
var _mobile := false
var _unit := 1.0
var _lance_points := PackedFloat32Array()
var _sparks := PackedFloat32Array()
var _embers := PackedFloat32Array()
var _dust_points := PackedFloat32Array()
var _ring_radius := 0.0
var _ring_alpha := 0.0

func initialize() -> bool:
	if not ClassDB.class_exists("NemsisKingSovereignDrive") or not ClassDB.can_instantiate("NemsisKingSovereignDrive"):
		push_error("Sovereign Drive requires the updated native library. Rebuild and restart Godot.")
		return false
	for method: String in ["sample", "sample_lance", "sample_sparks", "sample_embers", "sample_dust"]:
		if not ClassDB.class_has_method("NemsisKingSovereignDrive", method):
			push_error("Sovereign Drive native library is missing %s. Rebuild and restart Godot." % method)
			return false
	_native = ClassDB.instantiate("NemsisKingSovereignDrive") as RefCounted
	if not is_instance_valid(_native):
		return false
	_mobile = OS.has_feature("mobile")
	_axis = Node2D.new()
	_axis.name = "DriveAxis"
	add_child(_axis)
	_field = ColorRect.new()
	_field.name = "DriveField"
	_field.color = Color(0.0, 0.0, 0.0, 0.0)
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var field_material := ShaderMaterial.new()
	field_material.shader = DriveShader
	_field.material = field_material
	_axis.add_child(_field)
	_lance = Node2D.new()
	_lance.name = "DriveLance"
	_lance.draw.connect(_draw_lance)
	_axis.add_child(_lance)
	_dust_root = Node2D.new()
	_dust_root.name = "DriveDustAxis"
	add_child(_dust_root)
	_dust = Node2D.new()
	_dust.name = "DustPuffs"
	_dust.draw.connect(_draw_dust)
	_dust_root.add_child(_dust)
	_ring = Node2D.new()
	_ring.name = "LaunchRing"
	_ring.draw.connect(_draw_ring)
	add_child(_ring)
	hide()
	return true

# source: staff tip, target: contact point, feet: actor floor anchor, home: presentation anchor.
func sample(seconds: float, spec: Dictionary, source: Vector2, target: Vector2, feet: Vector2, home: Vector2, unit: float, enabled: bool) -> void:
	hide()
	if not enabled or not is_instance_valid(_native) or not is_instance_valid(_field):
		return
	var fps := float(spec.get("fps", 0.0))
	if not is_finite(seconds) or not is_finite(fps) or fps <= 0.0 or not is_finite(unit):
		return
	var travel := float(spec.get("travel_start", -1.0))
	var impact := float(spec.get("impact", -1.0))
	var recover := float(spec.get("recover", -1.0))
	var trail_end := float(spec.get("trail_end", -1.0))
	var end := float(spec.get("frames", -1.0))
	var return_end := float(spec.get("return_end", end))
	var frame := seconds * fps
	var phase: Variant = _native.call("sample", frame, fps, travel, impact, recover, trail_end, return_end, end)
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
	_lance_points = _native.call("sample_lance", frame, fps, travel, impact, recover, trail_end, return_end, end, distance_units)
	_sparks = _native.call("sample_sparks", frame, fps, travel, impact, recover, trail_end, return_end, end, distance_units)
	_embers = _native.call("sample_embers", frame, fps, travel, impact, recover, trail_end, return_end, end, distance_units)
	_dust_points = _native.call("sample_dust", frame, fps, travel, impact, recover, trail_end, return_end, end, distance_units)
	if not _lance_points is PackedFloat32Array or _lance_points.size() != LANCE_COUNT * 4:
		return
	if not _sparks is PackedFloat32Array or _sparks.size() != SPARK_COUNT * 4:
		return
	if not _embers is PackedFloat32Array or _embers.size() != EMBER_COUNT * 4:
		return
	if not _dust_points is PackedFloat32Array or _dust_points.size() != DUST_COUNT * 4:
		return
	# Lance axis: staff at the origin, contact on +x. Mirrored like the other drives.
	var padding := 120.0 * _unit
	var height := (200.0 if _mobile else 260.0) * _unit
	var field_width := distance + padding * 2.0
	var flip := -1.0 if delta.x < 0.0 else 1.0
	_axis.position = source
	_axis.rotation = delta.angle()
	_axis.scale = Vector2(1.0, flip)
	_field.position = Vector2(-padding, -height * 0.5)
	_field.size = Vector2(field_width, height)
	var field_mat := _field.material as ShaderMaterial
	field_mat.set_shader_parameter("elapsed", seconds)
	field_mat.set_shader_parameter("source_u", padding / field_width)
	field_mat.set_shader_parameter("target_u", (padding + distance) / field_width)
	field_mat.set_shader_parameter("aspect_ratio", field_width / height)
	field_mat.set_shader_parameter("gather", clampf(phase[0], 0.0, 1.0))
	field_mat.set_shader_parameter("drive", clampf(phase[1], 0.0, 1.0))
	field_mat.set_shader_parameter("contact", clampf(phase[2], 0.0, 1.0))
	field_mat.set_shader_parameter("retract", clampf(phase[3], 0.0, 1.0))
	field_mat.set_shader_parameter("fade", clampf(phase[5], 0.0, 1.0))
	field_mat.set_shader_parameter("flash", clampf(phase[6], 0.0, 1.0))
	field_mat.set_shader_parameter("detail_level", 0.0 if _mobile else 1.0)
	# Dust trails the feet in the same direction; it is not glued to the staff.
	_dust_root.position = feet
	_dust_root.rotation = delta.angle()
	_dust_root.scale = Vector2(1.0, flip)
	# Presentation ring at the home anchor, drawn flat on the floor.
	var age := seconds - travel / fps
	_ring.position = home
	_ring_radius = (22.0 + maxf(age, 0.0) * 100.0) * _unit
	var ring_t := clampf(age / 0.65, 0.0, 1.0)
	_ring_alpha = 0.0 if age < 0.0 else (1.0 - ring_t) * 0.55 * (1.0 - phase[5])
	_lance.queue_redraw()
	_dust.queue_redraw()
	_ring.queue_redraw()
	show()

# Draws the lance ribbon, sparks and embers in axis space, converted from units to pixels.
func _draw_lance() -> void:
	_draw_ribbon(_lance, true)
	_draw_ribbon(_lance, false)
	for i in range(SPARK_COUNT):
		var k := i * 4
		var alpha := _sparks[k + 2]
		if alpha <= 0.01:
			continue
		_lance.draw_circle(Vector2(_sparks[k], _sparks[k + 1]) * _unit, _sparks[k + 3] * _unit, Color(SPARK_TINT.r, SPARK_TINT.g, SPARK_TINT.b, alpha))
	for i in range(EMBER_COUNT):
		var k := i * 4
		var alpha := _embers[k + 2]
		if alpha <= 0.01:
			continue
		_lance.draw_circle(Vector2(_embers[k], _embers[k + 1]) * _unit, _embers[k + 3] * _unit, Color(EMBER_TINT.r, EMBER_TINT.g, EMBER_TINT.b, alpha))

# One continuous tapered ribbon per pass, so the lance has no segment seams.
func _draw_ribbon(canvas: Node2D, glow: bool) -> void:
	var count := _lance_points.size() / 4
	if count < 2:
		return
	var centers := PackedVector2Array()
	var halves := PackedFloat32Array()
	var alphas := PackedFloat32Array()
	for i in range(count):
		var k := i * 4
		centers.append(Vector2(_lance_points[k], _lance_points[k + 1]) * _unit)
		halves.append(maxf(_lance_points[k + 2] * _unit * (3.4 if glow else 1.0) * 0.5, 0.3))
		alphas.append(_lance_points[k + 3] * (0.35 if glow else 0.9))
	var tint := GLOW_TINT if glow else CORE_TINT
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in range(count):
		var prev: Vector2 = centers[maxi(i - 1, 0)]
		var nxt: Vector2 = centers[mini(i + 1, count - 1)]
		var tangent := nxt - prev
		if tangent.length_squared() < 0.0001:
			tangent = Vector2.RIGHT
		var normal := tangent.normalized().orthogonal()
		left.append(centers[i] + normal * halves[i])
		right.append(centers[i] - normal * halves[i])
	var polygon := PackedVector2Array()
	var colors := PackedColorArray()
	for i in range(count):
		polygon.append(left[i])
		colors.append(Color(tint.r, tint.g, tint.b, alphas[i]))
	for i in range(count - 1, -1, -1):
		polygon.append(right[i])
		colors.append(Color(tint.r, tint.g, tint.b, alphas[i]))
	canvas.draw_polygon(polygon, colors)
	if not glow and not _mobile:
		for i in range(count):
			if alphas[i] > 0.01:
				canvas.draw_circle(centers[i], halves[i], Color(tint.r, tint.g, tint.b, alphas[i]))

func _draw_dust() -> void:
	for i in range(DUST_COUNT):
		var k := i * 4
		var alpha := _dust_points[k + 2]
		if alpha <= 0.01:
			continue
		_dust.draw_circle(Vector2(_dust_points[k], _dust_points[k + 1]) * _unit, _dust_points[k + 3] * _unit, Color(DUST_TINT.r, DUST_TINT.g, DUST_TINT.b, alpha))

func _draw_ring() -> void:
	if _ring_alpha <= 0.01:
		return
	var points := PackedVector2Array()
	for i in range(RING_SEGMENTS + 1):
		var a := TAU * float(i) / float(RING_SEGMENTS)
		points.append(Vector2(cos(a) * _ring_radius, sin(a) * _ring_radius * 0.2))
	_ring.draw_polyline(points, Color(CORE_TINT.r, CORE_TINT.g, CORE_TINT.b, _ring_alpha), maxf(3.0 * _unit, 1.0))
