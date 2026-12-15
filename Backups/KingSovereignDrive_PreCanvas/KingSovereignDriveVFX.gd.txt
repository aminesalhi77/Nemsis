extends Node2D
## Dedicated Skeleton King / attack_mecha Sovereign Drive presentation.
## Cosmetic only: no hits, colliders, rewards, saves or damage.
## Every layer is sampled by the native library from the authored clip timing,
## so scrubbing or replaying the attack always produces the same frame.

const DriveShader: Shader = preload("res://Assets/VFX/Shaders/KingSovereignDrive.gdshader")
const REQUIRED_METHODS := ["sample", "sample_reach", "sample_lance", "sample_sparks", "sample_embers", "sample_dust", "sample_motes", "sample_ring", "sample_filaments", "sample_whip", "sample_afterglow", "sample_shards", "sample_rays", "sample_arcs", "sample_beads", "sample_scorch", "sample_flares", "sample_shockwave", "sample_spark_streaks", "sample_ember_trails", "sample_kickup", "sample_residue", "sample_glints", "sample_wind", "sample_contact_dust", "sample_cracks", "sample_heat", "sample_pulses", "sample_shed", "sample_dust_streaks", "sample_debris", "sample_echoes", "sample_sigil", "sample_judder", "sample_aftershock"]

const LANCE_COUNT := 40
const SPARK_COUNT := 24
const EMBER_COUNT := 16
const TRAIL_COUNT := 48
const DUST_COUNT := 12
const MOTE_COUNT := 20
const RING_COUNT := 32
const STRAND_COUNT := 3
const STRAND_POINTS := 24
const SHARD_COUNT := 14
const RAY_COUNT := 12
const WHIP_COUNT := 16
const AFTERGLOW_COUNT := 10
const ARC_COUNT := 4
const ARC_SEGMENTS := 8
const BEAD_COUNT := 6
const SCORCH_COUNT := 24
const FLARE_COUNT := 8
const SHOCK_COUNT := 32
const KICKUP_COUNT := 10
const RESIDUE_COUNT := 6
const GLINT_COUNT := 8
const WIND_COUNT := 6
const CONTACT_DUST_COUNT := 12
const CRACK_COUNT := 6
const CRACK_SEGMENTS := 6
const MAX_DRIVE_DISTANCE := 3000.0
const NATIVE_MAX_DISTANCE := 4900.0
const HEAT_STRANDS := 2
const HEAT_POINTS := 20
const PULSE_RINGS := 3
const PULSE_POINTS := 24
const SHED_COUNT := 10
const DUST_STREAK_COUNT := 8
const HOME_SEGMENTS := 48
const QUAD_STRIDE := 4
const SHARD_STRIDE := 5

const GLOW_TINT := Color(0.62, 0.30, 0.90)
const CORE_TINT := Color(1.0, 0.84, 0.56)
const SPARK_TINT := Color(1.0, 0.86, 0.6)
const EMBER_TINT := Color(0.76, 0.5, 0.98)
const DUST_TINT := Color(0.55, 0.45, 0.35)
const KICKUP_TINT := Color(0.7, 0.6, 0.5)
const CONTACT_DUST_TINT := Color(0.62, 0.55, 0.45)
const MOTE_TINT := Color(0.86, 0.66, 1.0)
const ARC_TINT := Color(0.94, 0.8, 1.0)
const SHARD_TINT := Color(1.0, 0.92, 0.72)
const RAY_TINT := Color(1.0, 0.78, 0.46)
const WHIP_TINT := Color(0.9, 0.6, 1.0)
const BEAD_TINT := Color(1.0, 0.9, 0.7)
const SCORCH_TINT := Color(0.22, 0.1, 0.34)
const FLARE_TINT := Color(1.0, 0.95, 0.8)
const GLINT_TINT := Color(1.0, 0.97, 0.92)
const HEAT_TINT := Color(1.0, 0.8, 0.95)
const STREAK_TINT := Color(1.0, 0.9, 0.7)
const DEBRIS_COUNT := 8
const ECHO_COUNT := 6
const SIGIL_COUNT := 12
const AFTERSHOCK_COUNT := 32
const DEBRIS_TINT := Color(0.5, 0.42, 0.34)
const ECHO_TINT := Color(1.0, 0.86, 0.62)
const SIGIL_TINT := Color(0.85, 0.7, 1.0)
const AFTERSHOCK_TINT := Color(1.0, 0.78, 0.5)

var _native: RefCounted
var _mobile := false
var _unit := 1.0
var _reach := 0.0
var _release := 1.0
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
var _flares := PackedFloat32Array()
var _shockwave := PackedFloat32Array()
var _streaks := PackedFloat32Array()
var _trails := PackedFloat32Array()
var _kickup := PackedFloat32Array()
var _residue := PackedFloat32Array()
var _glints := PackedFloat32Array()
var _wind := PackedFloat32Array()
var _contact_dust := PackedFloat32Array()
var _cracks := PackedFloat32Array()
var _heat := PackedFloat32Array()
var _pulses := PackedFloat32Array()
var _shed := PackedFloat32Array()
var _dust_streaks := PackedFloat32Array()
var _debris := PackedFloat32Array()
var _echoes := PackedFloat32Array()
var _sigil := PackedFloat32Array()
var _judder := PackedFloat32Array()
var _aftershock := PackedFloat32Array()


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
	# Same window as the native lance: it holds to the return and lets go just before home.
	_release = 1.0 - smoothstep(float(timing.return_end) - 0.3 * float(timing.fps), float(timing.return_end), seconds * float(timing.fps))
	var delta := target - source
	var distance := delta.length()
	if not is_finite(distance) or distance < 1.0 or distance > MAX_DRIVE_DISTANCE:
		return
	_unit = clampf(unit, 0.2, 4.0)
	# Native geometry is capped below its own limit. Long drives get a larger unit instead of being rejected;
	# the layout still spans the real distance because every point is scaled back by the same unit.
	_unit = maxf(_unit, distance / NATIVE_MAX_DISTANCE)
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
	_sample_layers(args)
	if not _layers_fit():
		return
	# Lance axis: staff at the origin, contact on +x. Mirrored like the other drives.
	var padding := 120.0 * _unit
	var height := (200.0 if _mobile else 260.0) * _unit
	var field_width := distance + padding * 2.0
	var flip := -1.0 if delta.x < 0.0 else 1.0
	# Contact judder shakes the staff for a moment; the field and layers ride along with it.
	_axis.position = source + Vector2(_judder[0], _judder[1]) * _unit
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


func _sample_layers(args: Array) -> void:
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
	_flares = _native.callv("sample_flares", args)
	_shockwave = _native.callv("sample_shockwave", args)
	_streaks = _native.callv("sample_spark_streaks", args)
	_trails = _native.callv("sample_ember_trails", args)
	_kickup = _native.callv("sample_kickup", args)
	_residue = _native.callv("sample_residue", args)
	_glints = _native.callv("sample_glints", args)
	_wind = _native.callv("sample_wind", args)
	_contact_dust = _native.callv("sample_contact_dust", args)
	_cracks = _native.callv("sample_cracks", args)
	_heat = _native.callv("sample_heat", args)
	_pulses = _native.callv("sample_pulses", args)
	_shed = _native.callv("sample_shed", args)
	_dust_streaks = _native.callv("sample_dust_streaks", args)
	_debris = _native.callv("sample_debris", args)
	_echoes = _native.callv("sample_echoes", args)
	_sigil = _native.callv("sample_sigil", args)
	_judder = _native.callv("sample_judder", args)
	_aftershock = _native.callv("sample_aftershock", args)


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
		and _fits(_scorch, SCORCH_COUNT * QUAD_STRIDE) \
		and _fits(_flares, FLARE_COUNT * QUAD_STRIDE) \
		and _fits(_shockwave, SHOCK_COUNT * QUAD_STRIDE) \
		and _fits(_streaks, SPARK_COUNT * QUAD_STRIDE) \
		and _fits(_trails, TRAIL_COUNT * QUAD_STRIDE) \
		and _fits(_kickup, KICKUP_COUNT * QUAD_STRIDE) \
		and _fits(_residue, RESIDUE_COUNT * QUAD_STRIDE) \
		and _fits(_glints, GLINT_COUNT * QUAD_STRIDE) \
		and _fits(_wind, WIND_COUNT * QUAD_STRIDE) \
		and _fits(_contact_dust, CONTACT_DUST_COUNT * QUAD_STRIDE) \
		and _fits(_cracks, CRACK_COUNT * CRACK_SEGMENTS * QUAD_STRIDE) \
		and _fits(_heat, HEAT_STRANDS * HEAT_POINTS * QUAD_STRIDE) \
		and _fits(_pulses, PULSE_RINGS * PULSE_POINTS * QUAD_STRIDE) \
		and _fits(_shed, SHED_COUNT * QUAD_STRIDE) \
		and _fits(_dust_streaks, DUST_STREAK_COUNT * QUAD_STRIDE) \
		and _fits(_debris, DEBRIS_COUNT * QUAD_STRIDE) \
		and _fits(_echoes, ECHO_COUNT * QUAD_STRIDE) \
		and _fits(_sigil, SIGIL_COUNT * QUAD_STRIDE) \
		and _fits(_judder, 2) \
		and _fits(_aftershock, AFTERSHOCK_COUNT * QUAD_STRIDE)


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
	mat.set_shader_parameter("release", clampf(_release, 0.0, 1.0))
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


# Low-end devices draw half of the scatter layers; every sampled value stays the same.
func _budget(count: int) -> int:
	return count if not _mobile else maxi(1, count / 2)


func _head_px() -> Vector2:
	var k := (LANCE_COUNT - 1) * QUAD_STRIDE
	return Vector2(_lance_points[k], _lance_points[k + 1]) * _unit


# Staff gather: arcs and motes spiral in, a closing charge ring and a core glow.
# Residue embers drift up from the staff as the drive finishes.
func _draw_gather() -> void:
	# Gather sigil: a flattened rune star on the ground at the staff. Closed polyline, alternating radii.
	var sigil_points := PackedVector2Array()
	var sigil_colors := PackedColorArray()
	for i in range(SIGIL_COUNT):
		var k := i * QUAD_STRIDE
		sigil_points.append(Vector2(_sigil[k], _sigil[k + 1]) * _unit)
		sigil_colors.append(Color(SIGIL_TINT.r, SIGIL_TINT.g, SIGIL_TINT.b, _sigil[k + 3]))
	sigil_points.append(sigil_points[0])
	sigil_colors.append(sigil_colors[0])
	_gather.draw_polyline_colors(sigil_points, sigil_colors, maxf(1.2 * _unit, 1.0))
	var glow := _phase[0] * (1.0 - _phase[1]) * (1.0 - _phase[5])
	if glow > 0.01:
		_gather.draw_circle(Vector2.ZERO, 16.0 * _unit, Color(GLOW_TINT.r, GLOW_TINT.g, GLOW_TINT.b, glow * 0.35))
		_gather.draw_circle(Vector2.ZERO, 5.0 * _unit, Color(CORE_TINT.r, CORE_TINT.g, CORE_TINT.b, glow * 0.6))
	for a in range(ARC_COUNT):
		var arc_points := PackedVector2Array()
		var arc_colors := PackedColorArray()
		for k in range(ARC_SEGMENTS):
			var q := (a * ARC_SEGMENTS + k) * QUAD_STRIDE
			arc_points.append(Vector2(_arcs[q], _arcs[q + 1]) * _unit)
			arc_colors.append(Color(ARC_TINT.r, ARC_TINT.g, ARC_TINT.b, _arcs[q + 3]))
		_gather.draw_polyline_colors(arc_points, arc_colors, maxf(_arcs[(a * ARC_SEGMENTS) * QUAD_STRIDE + 2] * _unit, 1.0))
	for r in range(PULSE_RINGS):
		var ring_points := PackedVector2Array()
		var ring_colors := PackedColorArray()
		for j in range(PULSE_POINTS):
			var q := (r * PULSE_POINTS + j) * QUAD_STRIDE
			ring_points.append(Vector2(_pulses[q], _pulses[q + 1]) * _unit)
			ring_colors.append(Color(MOTE_TINT.r, MOTE_TINT.g, MOTE_TINT.b, _pulses[q + 3]))
		ring_points.append(ring_points[0])
		ring_colors.append(ring_colors[0])
		_gather.draw_polyline_colors(ring_points, ring_colors, maxf(_pulses[(r * PULSE_POINTS) * QUAD_STRIDE + 2] * _unit, 1.0))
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
	_draw_particles(_gather, _residue, _budget(RESIDUE_COUNT), EMBER_TINT)


# Lance: glow and core ribbons, helical filaments, whip tail, wind streaks and
# flares from the head, afterglow ghosts, beads, glints, spark streaks, sparks,
# and the ember trails and embers on top.
func _draw_lance() -> void:
	# Afterimages sit behind the live lance: each ghost is a fading dot on the axis, thinner the older it is.
	for i in range(_budget(ECHO_COUNT)):
		var k := i * QUAD_STRIDE
		if _echoes[k + 3] <= 0.01:
			continue
		_lance.draw_circle(Vector2(_echoes[k], _echoes[k + 1]) * _unit, _echoes[k + 2] * _unit * 2.2, Color(ECHO_TINT.r, ECHO_TINT.g, ECHO_TINT.b, _echoes[k + 3]))
	for side in range(HEAT_STRANDS):
		var heat_points := PackedVector2Array()
		var heat_colors := PackedColorArray()
		for j in range(HEAT_POINTS):
			var q := (side * HEAT_POINTS + j) * QUAD_STRIDE
			heat_points.append(Vector2(_heat[q], _heat[q + 1]) * _unit)
			heat_colors.append(Color(HEAT_TINT.r, HEAT_TINT.g, HEAT_TINT.b, _heat[q + 3]))
		_lance.draw_polyline_colors(heat_points, heat_colors, maxf(1.0 * _unit, 1.0))
	_draw_ribbon(_lance, _lance_points, 0, LANCE_COUNT, true, GLOW_TINT, 1.0)
	_draw_ribbon(_lance, _lance_points, 0, LANCE_COUNT, false, CORE_TINT, 1.0)
	var strands := 1 if _mobile else STRAND_COUNT
	for s in range(strands):
		_draw_ribbon(_lance, _filaments, s * STRAND_POINTS * QUAD_STRIDE, STRAND_POINTS, false, WHIP_TINT, 0.7)
	_draw_ribbon(_lance, _whip, 0, WHIP_COUNT, false, WHIP_TINT, 1.0)
	var head := _head_px()
	for i in range(WIND_COUNT):
		var k := i * QUAD_STRIDE
		if _wind[k + 3] <= 0.01:
			continue
		_lance.draw_line(head, Vector2(_wind[k], _wind[k + 1]) * _unit, Color(WHIP_TINT.r, WHIP_TINT.g, WHIP_TINT.b, _wind[k + 3]), maxf(_wind[k + 2] * _unit, 1.0))
	for i in range(FLARE_COUNT):
		var k := i * QUAD_STRIDE
		if _flares[k + 3] <= 0.01:
			continue
		_lance.draw_line(head, head + Vector2(_flares[k], _flares[k + 1]) * _unit, Color(FLARE_TINT.r, FLARE_TINT.g, FLARE_TINT.b, _flares[k + 3]), maxf(_flares[k + 2] * _unit, 1.0))
	_draw_particles(_lance, _afterglow, _budget(AFTERGLOW_COUNT), GLOW_TINT)
	_draw_particles(_lance, _beads, BEAD_COUNT, BEAD_TINT)
	_draw_particles(_lance, _glints, _budget(GLINT_COUNT), GLINT_TINT)
	for i in range(SPARK_COUNT):
		var k := i * QUAD_STRIDE
		if _streaks[k + 3] <= 0.01 or _sparks[k + 2] <= 0.01:
			continue
		_lance.draw_line(Vector2(_sparks[k], _sparks[k + 1]) * _unit, Vector2(_streaks[k], _streaks[k + 1]) * _unit, Color(SPARK_TINT.r, SPARK_TINT.g, SPARK_TINT.b, minf(_streaks[k + 3], _sparks[k + 2])), maxf(_streaks[k + 2] * _unit, 1.0))
	_draw_particles(_lance, _sparks, SPARK_COUNT, SPARK_TINT)
	_draw_particles(_lance, _shed, SHED_COUNT, SPARK_TINT)
	_draw_particles(_lance, _trails, _budget(TRAIL_COUNT), EMBER_TINT)
	_draw_particles(_lance, _embers, EMBER_COUNT, EMBER_TINT)


# Contact burst: a scorch ring and cracks in the ground, a second shock ring,
# rays, shards, and a slow spread of contact dust.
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
	for c in range(CRACK_COUNT):
		var crack_points := PackedVector2Array()
		var crack_colors := PackedColorArray()
		for s in range(CRACK_SEGMENTS):
			var q := (c * CRACK_SEGMENTS + s) * QUAD_STRIDE
			crack_points.append(Vector2(_cracks[q], _cracks[q + 1]) * _unit)
			crack_colors.append(Color(SCORCH_TINT.r, SCORCH_TINT.g, SCORCH_TINT.b, _cracks[q + 3]))
		_burst.draw_polyline_colors(crack_points, crack_colors, maxf(1.0 * _unit, 1.0))
	var shock_points := PackedVector2Array()
	var shock_colors := PackedColorArray()
	for i in range(SHOCK_COUNT):
		var k := i * QUAD_STRIDE
		shock_points.append(Vector2(_shockwave[k], _shockwave[k + 1]) * _unit)
		shock_colors.append(Color(CORE_TINT.r, CORE_TINT.g, CORE_TINT.b, _shockwave[k + 3]))
	shock_points.append(shock_points[0])
	shock_colors.append(shock_colors[0])
	_burst.draw_polyline_colors(shock_points, shock_colors, maxf(2.0 * _unit, 1.0))
	# The aftershock is a fainter, wider ring that trails the main shock; it reads as the second hit.
	var after_points := PackedVector2Array()
	var after_colors := PackedColorArray()
	for i in range(AFTERSHOCK_COUNT):
		var q := i * QUAD_STRIDE
		after_points.append(Vector2(_aftershock[q], _aftershock[q + 1]) * _unit)
		after_colors.append(Color(AFTERSHOCK_TINT.r, AFTERSHOCK_TINT.g, AFTERSHOCK_TINT.b, _aftershock[q + 3]))
	after_points.append(after_points[0])
	after_colors.append(after_colors[0])
	_burst.draw_polyline_colors(after_points, after_colors, maxf(1.4 * _unit, 1.0))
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
	_draw_particles(_burst, _contact_dust, _budget(CONTACT_DUST_COUNT), CONTACT_DUST_TINT)
	# Debris is thrown forward off the target and falls back; it draws over the contact dust.
	_draw_particles(_burst, _debris, _budget(DEBRIS_COUNT), DEBRIS_TINT)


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


# Footfall kickup lifts from the feet; the trailing dust puffs follow them.
func _draw_dust() -> void:
	_draw_particles(_dust, _kickup, _budget(KICKUP_COUNT), KICKUP_TINT)
	for i in range(DUST_STREAK_COUNT):
		var k := i * QUAD_STRIDE
		if _dust_streaks[k + 3] <= 0.01:
			continue
		_dust.draw_line(Vector2.ZERO, Vector2(_dust_streaks[k], _dust_streaks[k + 1]) * _unit, Color(STREAK_TINT.r, STREAK_TINT.g, STREAK_TINT.b, _dust_streaks[k + 3]), maxf(_dust_streaks[k + 2] * _unit, 1.0))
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
