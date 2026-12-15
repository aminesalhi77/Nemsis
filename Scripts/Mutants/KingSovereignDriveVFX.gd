extends Node2D
## Dedicated Skeleton King / attack_mecha Sovereign Drive presentation.
## Cosmetic only: no hits, colliders, rewards, saves or damage.
## Every layer is sampled by the native library from the authored clip timing,
## so scrubbing or replaying the attack always produces the same frame.

const DriveShader: Shader = preload("res://Assets/VFX/Shaders/KingSovereignDrive.gdshader")
const REQUIRED_METHODS := ["sample", "sample_reach", "sample_lance", "sample_sparks", "sample_embers", "sample_dust", "sample_motes", "sample_ring", "sample_filaments", "sample_whip", "sample_afterglow", "sample_shards", "sample_rays", "sample_arcs", "sample_beads", "sample_scorch"]

const LANCE_COUNT := 40
const SPARK_COUNT := 24
const EMBER_COUNT := 16
const DUST_COUNT := 12
const MOTE_COUNT := 20
const RING_COUNT := 32
const STRAND_COUNT := 3
const STRAND_POINTS := 24
const SHARD_COUNT := 14
const RAY_COUNT := 12
const WHIP_COUNT := 16
const AFTERGLOW_COUNT := 10
const HOME_SEGMENTS := 48
const ARC_COUNT := 4
const ARC_SEGMENTS := 8
const BEAD_COUNT := 6
const SCORCH_COUNT := 24
const QUAD_STRIDE := 4
const SHARD_STRIDE := 5

const GLOW_TINT := Color(0.62, 0.30, 0.90)
const CORE_TINT := Color(1.0, 0.84, 0.56)
const SPARK_TINT := Color(1.0, 0.86, 0.6)
const EMBER_TINT := Color(0.76, 0.5, 0.98)
const DUST_TINT := Color(0.55, 0.45, 0.35)
const MOTE_TINT := Color(0.86, 0.66, 1.0)
const SHARD_TINT := Color(1.0, 0.92, 0.72)
const RAY_TINT := Color(1.0, 0.78, 0.46)
const WHIP_TINT := Color(0.9, 0.6, 1.0)
const BEAD_TINT := Color(1.0, 0.9, 0.7)
const ARC_TINT := Color(0.94, 0.8, 1.0)
const SCORCH_TINT := Color(0.22, 0.1, 0.34)

var _native: RefCounted
var _mobile := false
var _unit := 1.0
var _reach := 0.0
var _contact_px := 0.0
var _axis: Node2D
var _field: ColorRect
var _gather: Node2D
var _lance: Node2D
var _burst: Node2D
var _dust_root: Node2D
var _dust: Node2D
var _ring: Node2D
var _home_ring_radius := 0.0
var _home_ring_alpha := 0.0
var _home_inner_radius := 0.0
var _home_inner_alpha := 0.0
var _phase := PackedFloat32Array()
var _motes := PackedFloat32Array()
var _charge_ring := PackedFloat32Array()
var _lance_points := PackedFloat32Array()
var _filaments := PackedFloat32Array()
var _whip := PackedFloat32Array()
var _afterglow := PackedFloat32Array()
var _sparks := PackedFloat32Array()
var _embers := PackedFloat32Array()
var _shards := PackedFloat32Array()
var _rays := PackedFloat32Array()
var _dust_points := PackedFloat32Array()
var _arcs := PackedFloat32Array()
var _beads := PackedFloat32Array()
var _scorch := PackedFloat32Array()


func initialize() -> bool:
	if not ClassDB.class_exists("NemsisKingSovereignDrive") or not ClassDB.can_instantiate("NemsisKingSovereignDrive"):
		push_error("Sovereign Drive requires the updated native library. Rebuild and restart Godot.")
		return false
	for method: String in REQUIRED_METHODS:
		if not ClassDB.class_has_method("NemsisKingSovereignDrive", method):
			push_error("Sovereign Drive native library is missing %s. Rebuild and restart Godot." % method)
			return false
	_native = ClassDB.instantiate("NemsisKingSovereignDrive") as RefCounted
	if not is_instance_valid(_native):
		return false
	_mobile = OS.has_feature("mobile")
	_axis = _make_layer("DriveAxis", self, Callable())
	_field = ColorRect.new()
	_field.name = "DriveField"
	_field.color = Color(0.0, 0.0, 0.0, 0.0)
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var field_material := ShaderMaterial.new()
	field_material.shader = DriveShader
	_field.material = field_material
	_axis.add_child(_field)
	_gather = _make_layer("DriveGather", _axis, _draw_gather)
	_lance = _make_layer("DriveLance", _axis, _draw_lance)
	_burst = _make_layer("DriveBurst", _axis, _draw_burst)
	_dust_root = _make_layer("DriveDustAxis", self, Callable())
	_dust = _make_layer("DustPuffs", _dust_root, _draw_dust)
	_ring = _make_layer("LaunchRing", self, _draw_ring)
	hide()
	return true


# source: staff tip, target: contact point, feet: actor floor anchor, home: presentation anchor.
func sample(seconds: float, spec: Dictionary, source: Vector2, target: Vector2, feet: Vector2, home: Vector2, unit: float, enabled: bool) -> void:
	hide()
	if not enabled or not is_instance_valid(_native) or not is_instance_valid(_field):
		return
	if not is_finite(seconds) or not is_finite(unit):
		return
	var timing := _read_timing(spec)
	if timing.is_empty():
		return
	var base := _timing_args(seconds * float(timing.fps), timing)
	var delta := target - source
	var distance := delta.length()
	if not is_finite(distance) or distance < 1.0 or distance > 3000.0:
		return
	_unit = clampf(unit, 0.2, 4.0)
	var args := base.duplicate()
	args.append(distance / _unit)
	var reach: Variant = _native.callv("sample_reach", base)
	var phase: Variant = _native.callv("sample", base)
	if not phase is PackedFloat32Array or (phase as PackedFloat32Array).size() != 7 or not is_finite(float(reach)):
		return
	_phase = phase
	for value: float in _phase:
		if not is_finite(value):
			return
	if _phase[5] >= 0.999:
		return
	_reach = float(reach)
	_lance_points = _native.callv("sample_lance", args)
	_filaments = _native.callv("sample_filaments", args)
	_whip = _native.callv("sample_whip", args)
	_afterglow = _native.callv("sample_afterglow", args)
	_sparks = _native.callv("sample_sparks", args)
	_embers = _native.callv("sample_embers", args)
	_motes = _native.callv("sample_motes", args)
	_charge_ring = _native.callv("sample_ring", args)
	_shards = _native.callv("sample_shards", args)
	_rays = _native.callv("sample_rays", args)
	_dust_points = _native.callv("sample_dust", args)
	_arcs = _native.callv("sample_arcs", args)
	_beads = _native.callv("sample_beads", args)
	_scorch = _native.callv("sample_scorch", args)
	if not _layers_fit():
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
	_apply_field_params(seconds, padding / field_width, (padding + distance) / field_width, field_width / height)
	_contact_px = distance
	# Dust trails the feet in the same direction; it is not glued to the staff.
	_dust_root.position = feet
	_dust_root.rotation = delta.angle()
	_dust_root.scale = Vector2(1.0, flip)
	_ring.position = home
	_update_home_rings(seconds, timing)
	_redraw_layers()
	show()


func _make_layer(layer_name: String, parent: Node, draw_callback: Callable) -> Node2D:
	var layer := Node2D.new()
	layer.name = layer_name
	parent.add_child(layer)
	if draw_callback.is_valid():
		layer.draw.connect(draw_callback)
	return layer


func _read_timing(spec: Dictionary) -> Dictionary:
	var fps := float(spec.get("fps", 0.0))
	var end := float(spec.get("frames", -1.0))
	var timing := {
		"fps": fps,
		"travel": float(spec.get("travel_start", -1.0)),
		"impact": float(spec.get("impact", -1.0)),
		"recover": float(spec.get("recover", -1.0)),
		"trail_end": float(spec.get("trail_end", -1.0)),
		"return_end": float(spec.get("return_end", end)),
		"end": end,
	}
	for key: String in ["fps", "travel", "impact", "recover", "trail_end", "return_end", "end"]:
		if not is_finite(float(timing[key])):
			return {}
	# Same ordering the native sampler enforces.
	if fps <= 0.0 or float(timing.travel) <= 0.0 or float(timing.impact) <= float(timing.travel):
		return {}
	if float(timing.recover) <= float(timing.impact) or float(timing.trail_end) <= float(timing.impact):
		return {}
	if float(timing.return_end) <= float(timing.recover) or end <= float(timing.return_end):
		return {}
	return timing


func _timing_args(frame: float, timing: Dictionary) -> Array:
	return [frame, timing.fps, timing.travel, timing.impact, timing.recover, timing.trail_end, timing.return_end, timing.end]


func _fits(data: Variant, size: int) -> bool:
	return data is PackedFloat32Array and (data as PackedFloat32Array).size() == size


func _layers_fit() -> bool:
	return _fits(_lance_points, LANCE_COUNT * QUAD_STRIDE) \
		and _fits(_filaments, STRAND_COUNT * STRAND_POINTS * QUAD_STRIDE) \
		and _fits(_whip, WHIP_COUNT * QUAD_STRIDE) \
		and _fits(_afterglow, AFTERGLOW_COUNT * QUAD_STRIDE) \
		and _fits(_sparks, SPARK_COUNT * QUAD_STRIDE) \
		and _fits(_embers, EMBER_COUNT * QUAD_STRIDE) \
		and _fits(_motes, MOTE_COUNT * QUAD_STRIDE) \
		and _fits(_charge_ring, RING_COUNT * QUAD_STRIDE) \
		and _fits(_shards, SHARD_COUNT * SHARD_STRIDE) \
		and _fits(_rays, RAY_COUNT * QUAD_STRIDE) \
		and _fits(_dust_points, DUST_COUNT * QUAD_STRIDE) \
		and _fits(_arcs, ARC_COUNT * ARC_SEGMENTS * QUAD_STRIDE) \
		and _fits(_beads, BEAD_COUNT * QUAD_STRIDE) \
		and _fits(_scorch, SCORCH_COUNT * QUAD_STRIDE)


func _apply_field_params(seconds: float, source_u: float, target_u: float, aspect: float) -> void:
	var mat := _field.material as ShaderMaterial
	mat.set_shader_parameter("elapsed", seconds)
	mat.set_shader_parameter("source_u", source_u)
	mat.set_shader_parameter("target_u", target_u)
	mat.set_shader_parameter("aspect_ratio", aspect)
	mat.set_shader_parameter("gather", clampf(_phase[0], 0.0, 1.0))
	mat.set_shader_parameter("drive", clampf(_phase[1], 0.0, 1.0))
	mat.set_shader_parameter("contact", clampf(_phase[2], 0.0, 1.0))
	mat.set_shader_parameter("retract", clampf(_phase[3], 0.0, 1.0))
	mat.set_shader_parameter("ember", clampf(_phase[4], 0.0, 1.0))
	mat.set_shader_parameter("fade", clampf(_phase[5], 0.0, 1.0))
	mat.set_shader_parameter("flash", clampf(_phase[6], 0.0, 1.0))
	mat.set_shader_parameter("reach", clampf(_reach, 0.0, 1.0))
	mat.set_shader_parameter("detail_level", 0.0 if _mobile else 1.0)


func _update_home_rings(seconds: float, timing: Dictionary) -> void:
	var age := seconds - float(timing.travel) / float(timing.fps)
	_home_ring_radius = (22.0 + maxf(age, 0.0) * 100.0) * _unit
	_home_ring_alpha = 0.0 if age < 0.0 else (1.0 - clampf(age / 0.65, 0.0, 1.0)) * 0.55 * (1.0 - _phase[5])
	var inner_age := age - 0.12
	_home_inner_radius = (14.0 + maxf(inner_age, 0.0) * 70.0) * _unit
	_home_inner_alpha = 0.0 if inner_age < 0.0 else (1.0 - clampf(inner_age / 0.5, 0.0, 1.0)) * 0.35 * (1.0 - _phase[5])


func _redraw_layers() -> void:
	for layer: CanvasItem in [_gather, _lance, _burst, _dust, _ring]:
		layer.queue_redraw()


# Staff gather: spiralling motes, a closing charge ring and a core glow.
func _draw_gather() -> void:
	var glow := _phase[0] * (1.0 - _phase[1]) * (1.0 - _phase[5])
	if glow > 0.01:
		_gather.draw_circle(Vector2.ZERO, 16.0 * _unit, Color(GLOW_TINT.r, GLOW_TINT.g, GLOW_TINT.b, glow * 0.35))
		_gather.draw_circle(Vector2.ZERO, 5.0 * _unit, Color(CORE_TINT.r, CORE_TINT.g, CORE_TINT.b, glow * 0.6))
	for a in range(ARC_COUNT):
		var arc_points := PackedVector2Array()
		var arc_colors := PackedColorArray()
		for k in range(ARC_SEGMENTS):
			var i := a * ARC_SEGMENTS + k
			var q := i * QUAD_STRIDE
			arc_points.append(Vector2(_arcs[q], _arcs[q + 1]) * _unit)
			arc_colors.append(Color(ARC_TINT.r, ARC_TINT.g, ARC_TINT.b, _arcs[q + 3]))
		_gather.draw_polyline_colors(arc_points, arc_colors, maxf(_arcs[(a * ARC_SEGMENTS) * QUAD_STRIDE + 2] * _unit, 1.0))
	_draw_particles(_gather, _motes, MOTE_COUNT, MOTE_TINT)
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for i in range(RING_COUNT):
		var k := i * QUAD_STRIDE
		points.append(Vector2(_charge_ring[k], _charge_ring[k + 1]) * _unit)
		colors.append(Color(MOTE_TINT.r, MOTE_TINT.g, MOTE_TINT.b, _charge_ring[k + 3]))
	points.append(points[0])
	colors.append(colors[0])
	_gather.draw_polyline_colors(points, colors, maxf(1.6 * _unit, 1.0))


# Lance: glow and core ribbons, helical filaments, the whip tail, the afterglow,
# then sparks and embers on top.
func _draw_lance() -> void:
	_draw_ribbon(_lance, _lance_points, 0, LANCE_COUNT, true, GLOW_TINT, 1.0)
	_draw_ribbon(_lance, _lance_points, 0, LANCE_COUNT, false, CORE_TINT, 1.0)
	var strands := 1 if _mobile else STRAND_COUNT
	for s in range(strands):
		_draw_ribbon(_lance, _filaments, s * STRAND_POINTS * QUAD_STRIDE, STRAND_POINTS, false, WHIP_TINT, 0.7)
	_draw_ribbon(_lance, _whip, 0, WHIP_COUNT, false, WHIP_TINT, 1.0)
	var ghosts := AFTERGLOW_COUNT if not _mobile else AFTERGLOW_COUNT / 2
	_draw_particles(_lance, _afterglow, ghosts, GLOW_TINT)
	_draw_particles(_lance, _beads, BEAD_COUNT, BEAD_TINT)
	_draw_particles(_lance, _sparks, SPARK_COUNT, SPARK_TINT)
	_draw_particles(_lance, _embers, EMBER_COUNT, EMBER_TINT)


# Contact burst: rays pulse from the target, shards fly out and fall.
func _draw_burst() -> void:
	var contact := Vector2(_contact_px, 0.0)
	var scorch_points := PackedVector2Array()
	var scorch_colors := PackedColorArray()
	for i in range(SCORCH_COUNT):
		var k := i * QUAD_STRIDE
		scorch_points.append(Vector2(_scorch[k], _scorch[k + 1]) * _unit)
		scorch_colors.append(Color(SCORCH_TINT.r, SCORCH_TINT.g, SCORCH_TINT.b, _scorch[k + 3]))
	scorch_points.append(scorch_points[0])
	scorch_colors.append(scorch_colors[0])
	_burst.draw_polyline_colors(scorch_points, scorch_colors, maxf(1.8 * _unit, 1.0))
	for i in range(RAY_COUNT):
		var k := i * QUAD_STRIDE
		var alpha := _rays[k + 3]
		if alpha <= 0.01:
			continue
		var tip := contact + Vector2(_rays[k], _rays[k + 1]) * _unit
		_burst.draw_line(contact, tip, Color(RAY_TINT.r, RAY_TINT.g, RAY_TINT.b, alpha), maxf(_rays[k + 2] * _unit, 1.0))
	for i in range(SHARD_COUNT):
		var k := i * SHARD_STRIDE
		var alpha := _shards[k + 4]
		if alpha <= 0.01:
			continue
		var centre := Vector2(_shards[k], _shards[k + 1]) * _unit
		var half := Vector2.from_angle(_shards[k + 2]) * _shards[k + 3] * _unit * 0.5
		_burst.draw_line(centre - half, centre + half, Color(SHARD_TINT.r, SHARD_TINT.g, SHARD_TINT.b, alpha), maxf(1.6 * _unit, 1.0))


# One continuous tapered ribbon per pass, so the lance has no segment seams.
func _draw_ribbon(canvas: Node2D, data: PackedFloat32Array, start: int, count: int, glow: bool, tint: Color, strength: float) -> void:
	if count < 2 or data.size() < start + count * QUAD_STRIDE:
		return
	var centers := PackedVector2Array()
	var halves := PackedFloat32Array()
	var alphas := PackedFloat32Array()
	for i in range(count):
		var k := start + i * QUAD_STRIDE
		centers.append(Vector2(data[k], data[k + 1]) * _unit)
		halves.append(maxf(data[k + 2] * _unit * (3.4 if glow else 1.0) * 0.5, 0.3))
		alphas.append(clampf(data[k + 3] * (0.35 if glow else 0.9) * strength, 0.0, 1.0))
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


func _draw_particles(canvas: Node2D, data: PackedFloat32Array, count: int, tint: Color) -> void:
	for i in range(count):
		var k := i * QUAD_STRIDE
		var alpha := data[k + 2]
		if alpha <= 0.01:
			continue
		canvas.draw_circle(Vector2(data[k], data[k + 1]) * _unit, data[k + 3] * _unit, Color(tint.r, tint.g, tint.b, alpha))


func _draw_dust() -> void:
	_draw_particles(_dust, _dust_points, DUST_COUNT, DUST_TINT)


# Home anchor: an outer launch ring and a faster inner ring, drawn flat on the floor.
func _draw_ring() -> void:
	_draw_flat_ring(_ring, _home_ring_radius, _home_ring_alpha, 3.0 * _unit)
	_draw_flat_ring(_ring, _home_inner_radius, _home_inner_alpha, 1.5 * _unit)


func _draw_flat_ring(canvas: Node2D, radius: float, alpha: float, width: float) -> void:
	if alpha <= 0.01 or radius <= 0.0:
		return
	var points := PackedVector2Array()
	for i in range(HOME_SEGMENTS + 1):
		var a := TAU * float(i) / float(HOME_SEGMENTS)
		points.append(Vector2(cos(a) * radius, sin(a) * radius * 0.2))
	canvas.draw_polyline(points, Color(CORE_TINT.r, CORE_TINT.g, CORE_TINT.b, alpha), maxf(width, 1.0))
