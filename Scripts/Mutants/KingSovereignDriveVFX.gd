extends Node2D
## Dedicated Skeleton King / attack_mecha Sovereign Drive presentation.
## Cosmetic only: no hits, colliders, rewards, saves or damage.
## Every layer is sampled by the native library from the authored clip timing,
## so scrubbing or replaying the attack always produces the same frame.
##
## Canvas-free rebuild: every layer is a pooled Sprite2D on one soft glow texture, on an
## additive material. Lines are one stretched glow per segment between consecutive points,
## and particles are glow sprites. The lance field and the floor shaders stay on shaders.
## Each frame the native samples place the sprites. Every pooled sprite is set or hidden
## each frame, so a skipped or budgeted sprite never keeps a stale position.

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
const GLOW_SIZE := 64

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
var _glow: Texture2D
var _additive: CanvasItemMaterial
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

# Sprite pools. Each pool is sized for the full layer, and every sprite is set or hidden each frame.
var _gather_glow_pool: Array[Sprite2D] = []
var _sigil_pool: Array[Sprite2D] = []
var _arc_pool: Array[Sprite2D] = []
var _pulse_pool: Array[Sprite2D] = []
var _gather_mote_pool: Array[Sprite2D] = []
var _gather_ring_pool: Array[Sprite2D] = []
var _gather_residue_pool: Array[Sprite2D] = []
var _echo_pool: Array[Sprite2D] = []
var _heat_pool: Array[Sprite2D] = []
var _lance_glow_pool: Array[Sprite2D] = []
var _lance_core_pool: Array[Sprite2D] = []
var _filament_pool: Array[Sprite2D] = []
var _whip_pool: Array[Sprite2D] = []
var _wind_pool: Array[Sprite2D] = []
var _flare_pool: Array[Sprite2D] = []
var _afterglow_pool: Array[Sprite2D] = []
var _bead_pool: Array[Sprite2D] = []
var _glint_pool: Array[Sprite2D] = []
var _spark_streak_pool: Array[Sprite2D] = []
var _spark_pool: Array[Sprite2D] = []
var _shed_pool: Array[Sprite2D] = []
var _trail_pool: Array[Sprite2D] = []
var _ember_pool: Array[Sprite2D] = []
var _scorch_pool: Array[Sprite2D] = []
var _crack_pool: Array[Sprite2D] = []
var _shock_pool: Array[Sprite2D] = []
var _aftershock_pool: Array[Sprite2D] = []
var _ray_pool: Array[Sprite2D] = []
var _shard_pool: Array[Sprite2D] = []
var _contact_dust_pool: Array[Sprite2D] = []
var _debris_pool: Array[Sprite2D] = []
var _kickup_pool: Array[Sprite2D] = []
var _dust_streak_pool: Array[Sprite2D] = []
var _dust_point_pool: Array[Sprite2D] = []
var _home_outer_pool: Array[Sprite2D] = []
var _home_inner_pool: Array[Sprite2D] = []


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
	_glow = _make_glow_texture()
	_additive = CanvasItemMaterial.new()
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_axis = _make_layer("DriveAxis", self)
	_field = ColorRect.new()
	_field.name = "DriveField"
	_field.color = Color(0.0, 0.0, 0.0, 0.0)
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var field_material := ShaderMaterial.new()
	field_material.shader = DriveShader
	_field.material = field_material
	_axis.add_child(_field)
	# Gather, in axis space: sigil, core glow, arcs, pulses, motes, charge ring, residue.
	_gather = _make_layer("DriveGather", _axis)
	_gather_glow_pool = _pool(_gather, 2)
	_sigil_pool = _pool(_gather, SIGIL_COUNT)
	_arc_pool = _pool(_gather, ARC_COUNT * ARC_SEGMENTS)
	_pulse_pool = _pool(_gather, PULSE_RINGS * PULSE_POINTS)
	_gather_mote_pool = _pool(_gather, MOTE_COUNT)
	_gather_ring_pool = _pool(_gather, RING_COUNT)
	_gather_residue_pool = _pool(_gather, RESIDUE_COUNT)
	# Lance, in axis space: echoes, heat, glow and core ribbons, filaments, whip, wind, flares,
	# afterglow, beads, glints, spark streaks, sparks, shed, trails, embers.
	_lance = _make_layer("DriveLance", _axis)
	_echo_pool = _pool(_lance, ECHO_COUNT)
	_heat_pool = _pool(_lance, HEAT_STRANDS * HEAT_POINTS)
	_lance_glow_pool = _pool(_lance, LANCE_COUNT)
	_lance_core_pool = _pool(_lance, LANCE_COUNT)
	_filament_pool = _pool(_lance, STRAND_COUNT * STRAND_POINTS)
	_whip_pool = _pool(_lance, WHIP_COUNT)
	_wind_pool = _pool(_lance, WIND_COUNT)
	_flare_pool = _pool(_lance, FLARE_COUNT)
	_afterglow_pool = _pool(_lance, AFTERGLOW_COUNT)
	_bead_pool = _pool(_lance, BEAD_COUNT)
	_glint_pool = _pool(_lance, GLINT_COUNT)
	_spark_streak_pool = _pool(_lance, SPARK_COUNT)
	_spark_pool = _pool(_lance, SPARK_COUNT)
	_shed_pool = _pool(_lance, SHED_COUNT)
	_trail_pool = _pool(_lance, TRAIL_COUNT)
	_ember_pool = _pool(_lance, EMBER_COUNT)
	# Burst, in axis space: scorch, cracks, shock, aftershock, rays, shards, contact dust, debris.
	_burst = _make_layer("DriveBurst", _axis)
	_scorch_pool = _pool(_burst, SCORCH_COUNT)
	_crack_pool = _pool(_burst, CRACK_COUNT * CRACK_SEGMENTS)
	_shock_pool = _pool(_burst, SHOCK_COUNT)
	_aftershock_pool = _pool(_burst, AFTERSHOCK_COUNT)
	_ray_pool = _pool(_burst, RAY_COUNT)
	_shard_pool = _pool(_burst, SHARD_COUNT)
	_contact_dust_pool = _pool(_burst, CONTACT_DUST_COUNT)
	_debris_pool = _pool(_burst, DEBRIS_COUNT)
	# Dust trails the feet, in its own axis.
	_dust_root = _make_layer("DriveDustAxis", self)
	_dust = _make_layer("DustPuffs", _dust_root)
	_kickup_pool = _pool(_dust, KICKUP_COUNT)
	_dust_streak_pool = _pool(_dust, DUST_STREAK_COUNT)
	_dust_point_pool = _pool(_dust, DUST_COUNT)
	# Home rings, flat on the floor.
	_ring = _make_layer("LaunchRing", self)
	_home_outer_pool = _pool(_ring, HOME_SEGMENTS)
	_home_inner_pool = _pool(_ring, HOME_SEGMENTS)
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
	_apply_layers()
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


func _make_layer(layer_name: String, parent: Node) -> Node2D:
	var layer := Node2D.new()
	layer.name = layer_name
	parent.add_child(layer)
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


# Low-end devices draw half of the scatter layers; every sampled value stays the same.
func _budget(count: int) -> int:
	return count if not _mobile else maxi(1, count / 2)


func _head_px() -> Vector2:
	var k := (LANCE_COUNT - 1) * QUAD_STRIDE
	return Vector2(_lance_points[k], _lance_points[k + 1]) * _unit


# Every layer, in the order the old canvas drew them.
func _apply_layers() -> void:
	_apply_gather()
	_apply_lance()
	_apply_burst()
	_apply_dust()
	_apply_home_rings()


# Staff gather: arcs and motes spiral in, a closing charge ring and a core glow.
# Residue embers drift up from the staff as the drive finishes.
func _apply_gather() -> void:
	# Gather sigil: a flattened rune star on the ground at the staff. Closed, alternating radii.
	_path(_sigil_pool, 0, _points(_sigil, 0, SIGIL_COUNT, QUAD_STRIDE), _column(_sigil, 0, SIGIL_COUNT, QUAD_STRIDE, 3), _fill(SIGIL_COUNT, 1.2 * _unit), SIGIL_TINT, true)
	var glow := _phase[0] * (1.0 - _phase[1]) * (1.0 - _phase[5])
	if glow > 0.01:
		_place(_gather_glow_pool[0], Vector2.ZERO, 16.0 * _unit * 2.0, GLOW_TINT, glow * 0.35)
		_place(_gather_glow_pool[1], Vector2.ZERO, 5.0 * _unit * 2.0, CORE_TINT, glow * 0.6)
	else:
		_gather_glow_pool[0].visible = false
		_gather_glow_pool[1].visible = false
	for a in range(ARC_COUNT):
		var start := a * ARC_SEGMENTS
		var width := _arcs[(a * ARC_SEGMENTS) * QUAD_STRIDE + 2] * _unit
		_path(_arc_pool, start, _points(_arcs, start * QUAD_STRIDE, ARC_SEGMENTS, QUAD_STRIDE), _column(_arcs, start * QUAD_STRIDE, ARC_SEGMENTS, QUAD_STRIDE, 3), _fill(ARC_SEGMENTS, width), ARC_TINT, false)
	for r in range(PULSE_RINGS):
		var start := r * PULSE_POINTS
		var width := _pulses[(r * PULSE_POINTS) * QUAD_STRIDE + 2] * _unit
		_path(_pulse_pool, start, _points(_pulses, start * QUAD_STRIDE, PULSE_POINTS, QUAD_STRIDE), _column(_pulses, start * QUAD_STRIDE, PULSE_POINTS, QUAD_STRIDE, 3), _fill(PULSE_POINTS, width), MOTE_TINT, true)
	_particles(_gather_mote_pool, _motes, MOTE_COUNT, MOTE_TINT)
	_path(_gather_ring_pool, 0, _points(_charge_ring, 0, RING_COUNT, QUAD_STRIDE), _column(_charge_ring, 0, RING_COUNT, QUAD_STRIDE, 3), _fill(RING_COUNT, 1.6 * _unit), MOTE_TINT, true)
	_particles(_gather_residue_pool, _residue, _budget(RESIDUE_COUNT), EMBER_TINT)


# Lance: glow and core ribbons, helical filaments, whip tail, wind streaks and
# flares from the head, afterglow ghosts, beads, glints, spark streaks, sparks,
# and the ember trails and embers on top.
func _apply_lance() -> void:
	# Afterimages sit behind the live lance: each ghost is a fading dot on the axis, thinner the older it is.
	var echo_count := _budget(ECHO_COUNT)
	for i in range(ECHO_COUNT):
		var sprite: Sprite2D = _echo_pool[i]
		var k := i * QUAD_STRIDE
		if i >= echo_count:
			sprite.visible = false
			continue
		_place(sprite, Vector2(_echoes[k], _echoes[k + 1]) * _unit, _echoes[k + 2] * _unit * 2.2 * 2.0, ECHO_TINT, _echoes[k + 3])
	for side in range(HEAT_STRANDS):
		var start := side * HEAT_POINTS
		_path(_heat_pool, start, _points(_heat, start * QUAD_STRIDE, HEAT_POINTS, QUAD_STRIDE), _column(_heat, start * QUAD_STRIDE, HEAT_POINTS, QUAD_STRIDE, 3), _fill(HEAT_POINTS, 1.0 * _unit), HEAT_TINT, false)
	_ribbon(_lance_glow_pool, 0, _lance_points, 0, LANCE_COUNT, true, GLOW_TINT, 1.0)
	_ribbon(_lance_core_pool, 0, _lance_points, 0, LANCE_COUNT, false, CORE_TINT, 1.0)
	var strands := 1 if _mobile else STRAND_COUNT
	for s in range(STRAND_COUNT):
		var start := s * STRAND_POINTS
		if s < strands:
			_ribbon(_filament_pool, start, _filaments, start * QUAD_STRIDE, STRAND_POINTS, false, WHIP_TINT, 0.7)
		else:
			_hide_range(_filament_pool, start, start + STRAND_POINTS)
	_ribbon(_whip_pool, 0, _whip, 0, WHIP_COUNT, false, WHIP_TINT, 1.0)
	var head := _head_px()
	for i in range(WIND_COUNT):
		var k := i * QUAD_STRIDE
		_streak(_wind_pool[i], head, Vector2(_wind[k], _wind[k + 1]) * _unit, maxf(_wind[k + 2] * _unit, 1.0), WHIP_TINT, _wind[k + 3])
	for i in range(FLARE_COUNT):
		var k := i * QUAD_STRIDE
		_streak(_flare_pool[i], head, head + Vector2(_flares[k], _flares[k + 1]) * _unit, maxf(_flares[k + 2] * _unit, 1.0), FLARE_TINT, _flares[k + 3])
	_particles(_afterglow_pool, _afterglow, _budget(AFTERGLOW_COUNT), GLOW_TINT)
	_particles(_bead_pool, _beads, BEAD_COUNT, BEAD_TINT)
	_particles(_glint_pool, _glints, _budget(GLINT_COUNT), GLINT_TINT)
	for i in range(SPARK_COUNT):
		var k := i * QUAD_STRIDE
		var alpha := minf(_streaks[k + 3], _sparks[k + 2])
		_streak(_spark_streak_pool[i], Vector2(_sparks[k], _sparks[k + 1]) * _unit, Vector2(_streaks[k], _streaks[k + 1]) * _unit, maxf(_streaks[k + 2] * _unit, 1.0), SPARK_TINT, alpha)
	_particles(_spark_pool, _sparks, SPARK_COUNT, SPARK_TINT)
	_particles(_shed_pool, _shed, SHED_COUNT, SPARK_TINT)
	_particles(_trail_pool, _trails, _budget(TRAIL_COUNT), EMBER_TINT)
	_particles(_ember_pool, _embers, EMBER_COUNT, EMBER_TINT)


# Contact burst: a scorch ring and cracks in the ground, a second shock ring,
# rays, shards, and a slow spread of contact dust.
func _apply_burst() -> void:
	var contact := Vector2(_contact_px, 0.0)
	_path(_scorch_pool, 0, _points(_scorch, 0, SCORCH_COUNT, QUAD_STRIDE), _column(_scorch, 0, SCORCH_COUNT, QUAD_STRIDE, 3), _fill(SCORCH_COUNT, 1.8 * _unit), SCORCH_TINT, true)
	for c in range(CRACK_COUNT):
		var start := c * CRACK_SEGMENTS
		_path(_crack_pool, start, _points(_cracks, start * QUAD_STRIDE, CRACK_SEGMENTS, QUAD_STRIDE), _column(_cracks, start * QUAD_STRIDE, CRACK_SEGMENTS, QUAD_STRIDE, 3), _fill(CRACK_SEGMENTS, 1.0 * _unit), SCORCH_TINT, false)
	_path(_shock_pool, 0, _points(_shockwave, 0, SHOCK_COUNT, QUAD_STRIDE), _column(_shockwave, 0, SHOCK_COUNT, QUAD_STRIDE, 3), _fill(SHOCK_COUNT, 2.0 * _unit), CORE_TINT, true)
	# The aftershock is a fainter, wider ring that trails the main shock; it reads as the second hit.
	_path(_aftershock_pool, 0, _points(_aftershock, 0, AFTERSHOCK_COUNT, QUAD_STRIDE), _column(_aftershock, 0, AFTERSHOCK_COUNT, QUAD_STRIDE, 3), _fill(AFTERSHOCK_COUNT, 1.4 * _unit), AFTERSHOCK_TINT, true)
	for i in range(RAY_COUNT):
		var k := i * QUAD_STRIDE
		var tip := contact + Vector2(_rays[k], _rays[k + 1]) * _unit
		_streak(_ray_pool[i], contact, tip, maxf(_rays[k + 2] * _unit, 1.0), RAY_TINT, _rays[k + 3])
	for i in range(SHARD_COUNT):
		var k := i * SHARD_STRIDE
		var centre := Vector2(_shards[k], _shards[k + 1]) * _unit
		var half := Vector2.from_angle(_shards[k + 2]) * _shards[k + 3] * _unit * 0.5
		_streak(_shard_pool[i], centre - half, centre + half, maxf(1.6 * _unit, 1.0), SHARD_TINT, _shards[k + 4])
	_particles(_contact_dust_pool, _contact_dust, _budget(CONTACT_DUST_COUNT), CONTACT_DUST_TINT)
	# Debris is thrown forward off the target and falls back; it draws over the contact dust.
	_particles(_debris_pool, _debris, _budget(DEBRIS_COUNT), DEBRIS_TINT)


# Footfall kickup lifts from the feet; the trailing dust puffs follow them.
func _apply_dust() -> void:
	_particles(_kickup_pool, _kickup, _budget(KICKUP_COUNT), KICKUP_TINT)
	for i in range(DUST_STREAK_COUNT):
		var k := i * QUAD_STRIDE
		_streak(_dust_streak_pool[i], Vector2.ZERO, Vector2(_dust_streaks[k], _dust_streaks[k + 1]) * _unit, maxf(_dust_streaks[k + 2] * _unit, 1.0), STREAK_TINT, _dust_streaks[k + 3])
	_particles(_dust_point_pool, _dust_points, DUST_COUNT, DUST_TINT)


# Home anchor: an outer launch ring and a faster inner ring, drawn flat on the floor.
func _apply_home_rings() -> void:
	_flat_ring(_home_outer_pool, _home_ring_radius, _home_ring_alpha, 3.0 * _unit)
	_flat_ring(_home_inner_pool, _home_inner_radius, _home_inner_alpha, 1.5 * _unit)


func _flat_ring(pool: Array[Sprite2D], radius: float, alpha: float, width: float) -> void:
	if alpha <= 0.01 or radius <= 0.0:
		_hide_range(pool, 0, pool.size())
		return
	var pts := PackedVector2Array()
	for i in range(HOME_SEGMENTS):
		var a := TAU * float(i) / float(HOME_SEGMENTS)
		pts.append(Vector2(cos(a) * radius, sin(a) * radius * 0.2))
	_path(pool, 0, pts, _fill(HOME_SEGMENTS, alpha), _fill(HOME_SEGMENTS, width), CORE_TINT, true)


# One continuous tapered ribbon per pass: one stretched glow per segment, width from the
# native half-width at each end. The glow pass is wider and dimmer than the core pass.
func _ribbon(pool: Array[Sprite2D], start: int, data: PackedFloat32Array, offset: int, count: int, glow: bool, tint: Color, strength: float) -> void:
	var factor := 3.4 if glow else 1.0
	var alpha_scale := 0.35 if glow else 0.9
	for i in range(count):
		var sprite: Sprite2D = pool[start + i]
		var k0 := offset + i * QUAD_STRIDE
		var k1 := k0 + QUAD_STRIDE
		if i >= count - 1 or data.size() < offset + count * QUAD_STRIDE:
			sprite.visible = false
			continue
		var a := Vector2(data[k0], data[k0 + 1]) * _unit
		var b := Vector2(data[k1], data[k1 + 1]) * _unit
		var width := (data[k0 + 2] + data[k1 + 2]) * 0.5 * _unit * factor
		var alpha := clampf((data[k0 + 3] + data[k1 + 3]) * 0.5 * alpha_scale * strength, 0.0, 1.0)
		_streak(sprite, a, b, maxf(width, 0.6), tint, alpha)


# A stroke through a list of points, one stretched glow per segment. Closed paths also join
# the last point to the first. Every sprite in the range is set or hidden.
func _path(pool: Array[Sprite2D], start: int, pts: PackedVector2Array, alphas: PackedFloat32Array, widths: PackedFloat32Array, tint: Color, closed: bool) -> void:
	var n := pts.size()
	var segments := n if closed else n - 1
	for i in range(n):
		var sprite: Sprite2D = pool[start + i]
		if i >= segments:
			sprite.visible = false
			continue
		var j := (i + 1) % n
		var width := (widths[i] + widths[j]) * 0.5
		var alpha := (alphas[i] + alphas[j]) * 0.5
		_streak(sprite, pts[i], pts[j], maxf(width, 1.0), tint, alpha)


# Scatter particles (x, y, alpha, size). Only the first `shown_count` are shown.
func _particles(pool: Array[Sprite2D], data: PackedFloat32Array, shown_count: int, tint: Color) -> void:
	for i in range(pool.size()):
		var sprite: Sprite2D = pool[i]
		var k := i * QUAD_STRIDE
		if i >= shown_count or data.size() < k + QUAD_STRIDE:
			sprite.visible = false
			continue
		_place(sprite, Vector2(data[k], data[k + 1]) * _unit, data[k + 3] * _unit * 2.0, tint, data[k + 2])


func _hide_range(pool: Array[Sprite2D], from: int, to: int) -> void:
	for i in range(from, mini(to, pool.size())):
		pool[i].visible = false


func _points(data: PackedFloat32Array, start: int, count: int, stride: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(count):
		var k := start + i * stride
		pts.append(Vector2(data[k], data[k + 1]) * _unit)
	return pts


func _column(data: PackedFloat32Array, start: int, count: int, stride: int, offset: int) -> PackedFloat32Array:
	var values := PackedFloat32Array()
	for i in range(count):
		values.append(data[start + i * stride + offset])
	return values


func _fill(count: int, value: float) -> PackedFloat32Array:
	var values := PackedFloat32Array()
	values.resize(count)
	values.fill(value)
	return values


## Soft radial glow texture, built once. No draw calls.
func _make_glow_texture() -> Texture2D:
	var image := Image.create(GLOW_SIZE, GLOW_SIZE, false, Image.FORMAT_RGBA8)
	var half := float(GLOW_SIZE) * 0.5
	for y in range(GLOW_SIZE):
		for x in range(GLOW_SIZE):
			var d := Vector2(float(x) + 0.5 - half, float(y) + 0.5 - half).length() / half
			var a := clampf(1.0 - d, 0.0, 1.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, a * a))
	return ImageTexture.create_from_image(image)


# Every Sovereign Drive layer is a light, so every pooled sprite is additive.
func _pool(parent: Node2D, count: int) -> Array[Sprite2D]:
	var pool: Array[Sprite2D] = []
	for i in range(count):
		var sprite := Sprite2D.new()
		sprite.texture = _glow
		sprite.material = _additive
		sprite.visible = false
		parent.add_child(sprite)
		pool.append(sprite)
	return pool


# Place one round glow at a point. Diameter is in pixels.
func _place(sprite: Sprite2D, at: Vector2, diameter: float, colour: Color, alpha: float) -> void:
	if alpha <= 0.01 or diameter <= 0.05:
		sprite.visible = false
		return
	sprite.visible = true
	sprite.position = at
	sprite.rotation = 0.0
	sprite.scale = Vector2.ONE * (diameter / float(GLOW_SIZE))
	sprite.modulate = Color(colour.r, colour.g, colour.b, clampf(alpha, 0.0, 1.0))


# Place one stretched glow between two points. Width is the full stroke width in pixels.
func _streak(sprite: Sprite2D, from: Vector2, to: Vector2, width: float, colour: Color, alpha: float) -> void:
	var delta := to - from
	var length := delta.length()
	if alpha <= 0.01 or length <= 0.05:
		sprite.visible = false
		return
	sprite.visible = true
	sprite.position = (from + to) * 0.5
	sprite.rotation = delta.angle()
	sprite.scale = Vector2(length + width * 2.0, width * 3.0) / float(GLOW_SIZE)
	sprite.modulate = Color(colour.r, colour.g, colour.b, clampf(alpha, 0.0, 1.0))
