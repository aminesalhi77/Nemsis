extends Node2D
## Dedicated Pyro / attack_pyro Cinder Cast presentation (PL6, canvas-free rebuild).
## Cosmetic only: no hits, colliders, rewards, saves or damage.
##
## The orb charges with a hot coil, then a cinder bolt leaves the orb and flies toward
## the target. Bolt space is rotated to face the target, so a bolt aimed high, low or
## across the field reads correctly. The floor rings stay under the Pyro's feet, and the
## scorch, impact rings and sparks stay at the contact point, unrotated.
##
## Every layer is a pooled Sprite2D that shares one soft glow texture. Light layers use an
## additive material and the smoke and scorch use a normal blend, so they darken. Each frame
## the native samples place the sprites, so no draw_* call is used. The bolt flame is still
## the shader field. The clock sets everything, so scrubbing gives the same frame.
##
## Coordinate spaces match pyro_cinder_cast.h: bolt space has its origin at the orb
## socket, +x toward the target. Floor space is at the Pyro's feet. Contact space is at
## the target.

const BoltShader: Shader = preload("res://Assets/VFX/Shaders/PyroCinderCast.gdshader")
const NATIVE_CLASS := "NemsisPyroCinderCast"
const REQUIRED_METHODS := [
	"sample_charge", "sample_motes", "sample_bolt", "sample_wisps", "sample_embers",
	"sample_smoke", "sample_launch", "sample_floor", "sample_rings", "sample_scorch",
	"sample_sparks", "sample_lights",
]
const CHARGE_RINGS := 3
const CHARGE_POINTS := 20
const MOTE_COUNT := 10
const BOLT_COLUMNS := 25
const WISP_COUNT := 12
const EMBER_COUNT := 20
const SMOKE_COUNT := 12
const LAUNCH_COUNT := 14
const FLOOR_RINGS := 3
const FLOOR_POINTS := 33
const IMPACT_RINGS := 2
const IMPACT_POINTS := 32
const SCORCH_POINTS := 28
const SPARK_COUNT := 18
const LIGHT_COUNT := 3
const MAX_DISTANCE := 4900.0
const MIN_DISTANCE := 1.0
const PAD := 14.0
const FIELD_HEIGHT := 56.0
const GLOW_SIZE := 64
const CORE := Color(1.0, 0.86, 0.5)
const HOT := Color(1.0, 0.36, 0.08)
const EMBER := Color(1.0, 0.7, 0.3)
const FLOOR_TINT := Color(1.0, 0.45, 0.15)
const SMOKE := Color(0.24, 0.12, 0.07)
const SCORCH_TINT := Color(0.08, 0.04, 0.03)
const EMBER_SATURATION := 0.85
# Embers are drawn larger so they read as sparks lifting off the flame.
const EMBER_SIZE_SCALE := 1.5
const MOTE_SATURATION := 0.8
const BOLT_WIDTH := 1.0
const LAUNCH_WIDTH := 1.4
const SPARK_WIDTH := 1.6

var _native: RefCounted
var _mobile := false
var _unit := 1.0
# True before the authored contact frame. Pre-contact lights carry the "windup" tag.
var _pre_contact := false
var _home := Vector2.ZERO
var _feet := Vector2.ZERO
var _target := Vector2.ZERO
var _angle := 0.0
var _distance := MIN_DISTANCE
var _bolt_root: Node2D
var _field: ColorRect
var _floor: Node2D
var _contact: Node2D
var _glow: Texture2D
var _additive: CanvasItemMaterial
var _smoke_pool: Array[Sprite2D] = []
var _bolt_pool: Array[Sprite2D] = []
var _wisp_pool: Array[Sprite2D] = []
var _ember_pool: Array[Sprite2D] = []
var _launch_pool: Array[Sprite2D] = []
var _mote_pool: Array[Sprite2D] = []
var _charge_pool: Array[Sprite2D] = []
var _floor_pool: Array[Sprite2D] = []
var _scorch_pool: Array[Sprite2D] = []
var _ring_pool: Array[Sprite2D] = []
var _spark_pool: Array[Sprite2D] = []
var _charge := PackedFloat32Array()
var _motes := PackedFloat32Array()
var _bolt := PackedFloat32Array()
var _wisps := PackedFloat32Array()
var _embers := PackedFloat32Array()
var _smoke := PackedFloat32Array()
var _launch := PackedFloat32Array()
var _floor_rings := PackedFloat32Array()
var _rings := PackedFloat32Array()
var _scorch := PackedFloat32Array()
var _sparks := PackedFloat32Array()
var _lights := PackedFloat32Array()
var _intensity := 0.0


func initialize() -> bool:
	if not ClassDB.class_exists(NATIVE_CLASS) or not ClassDB.can_instantiate(NATIVE_CLASS):
		push_error("Pyro Cinder Cast requires the updated native library. Rebuild and restart Godot.")
		return false
	for method: String in REQUIRED_METHODS:
		if not ClassDB.class_has_method(NATIVE_CLASS, method):
			push_error("Pyro Cinder Cast native library is missing %s. Rebuild and restart Godot." % method)
			return false
	_native = ClassDB.instantiate(NATIVE_CLASS) as RefCounted
	if not is_instance_valid(_native):
		return false
	_mobile = OS.has_feature("mobile")
	_glow = _make_glow_texture()
	_additive = CanvasItemMaterial.new()
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_bolt_root = Node2D.new()
	_bolt_root.name = "PyroBolt"
	add_child(_bolt_root)
	_field = ColorRect.new()
	_field.name = "PyroBoltField"
	_field.color = Color(0.0, 0.0, 0.0, 0.0)
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var field_material := ShaderMaterial.new()
	field_material.shader = BoltShader
	_field.material = field_material
	_bolt_root.add_child(_field)
	# Draw order in bolt space, back to front: smoke, bolt, wisps, embers, launch, motes, coil.
	_smoke_pool = _pool(_bolt_root, SMOKE_COUNT, false)
	_bolt_pool = _pool(_bolt_root, 2 * BOLT_COLUMNS, true)
	_wisp_pool = _pool(_bolt_root, WISP_COUNT, true)
	_ember_pool = _pool(_bolt_root, EMBER_COUNT, true)
	_launch_pool = _pool(_bolt_root, LAUNCH_COUNT, true)
	_mote_pool = _pool(_bolt_root, MOTE_COUNT, true)
	_charge_pool = _pool(_bolt_root, CHARGE_RINGS * CHARGE_POINTS, true)
	_floor = Node2D.new()
	_floor.name = "PyroFloor"
	add_child(_floor)
	_floor_pool = _pool(_floor, FLOOR_RINGS * FLOOR_POINTS, true)
	_contact = Node2D.new()
	_contact.name = "PyroContact"
	add_child(_contact)
	_scorch_pool = _pool(_contact, SCORCH_POINTS - 1, false)
	_ring_pool = _pool(_contact, IMPACT_RINGS * IMPACT_POINTS, true)
	_spark_pool = _pool(_contact, SPARK_COUNT, true)
	return true


## Sample every layer at the given clip time. The socket is the orb, the feet are the
## Pyro's feet, and the target is the contact point. All are in the VFX canvas, as the
## composer's commands are (AttackVFX passes them through to_local).
func sample(seconds: float, spec: Dictionary, home: Vector2, target: Vector2, feet: Vector2, unit: float, enabled: bool) -> void:
	if not enabled or not is_instance_valid(_native) or not is_instance_valid(_field):
		hide()
		return
	var timing := _read_timing(spec)
	if timing.is_empty():
		hide()
		return
	var delta := target - home
	_unit = clampf(unit, 0.2, 4.0)
	_home = home
	_feet = feet
	_target = target
	_angle = delta.angle() if delta.length() > 0.001 else 0.0
	_distance = clampf(delta.length() / _unit, MIN_DISTANCE, MAX_DISTANCE)
	var frame := seconds * float(timing["fps"])
	_pre_contact = seconds < float(timing["impact"]) / float(timing["fps"])
	if not _sample_layers(frame, timing):
		hide()
		return
	show()
	_update_bolt(seconds, timing, frame)
	_apply_layers()


## Warm lights for battle lighting: the bolt head while it flies, the contact flash, and
## the launch flare at the orb. Surge-space lights are rotated to the target here.
func light_commands(role: String) -> Array:
	var commands: Array = []
	if _lights.size() < LIGHT_COUNT * 5 or not visible:
		return commands
	for i in range(LIGHT_COUNT):
		var k := i * 5
		var strength := _lights[k + 2]
		if strength <= 0.01:
			continue
		var local := Vector2(_lights[k], _lights[k + 1]) * _unit
		var position := _home + local.rotated(_angle)
		var diameter := _lights[k + 3] * _unit
		var colour := Color.from_hsv(fposmod(_lights[k + 4], 1.0), 0.6, 1.0, clampf(strength, 0.0, 1.0))
		commands.append({
			"kind": "sprite",
			"texture": "glow",
			"position": position,
			"size": Vector2.ONE * diameter,
			"angle": 0.0,
			"color": colour,
			"blend": "add",
			"role": "windup" if _pre_contact else role,
			"environment_light": true,
		})
	return commands


func _read_timing(spec: Dictionary) -> Dictionary:
	var fps := float(spec.get("fps", 0.0))
	var release := float(spec.get("release", -1.0))
	var impact := float(spec.get("impact", -1.0))
	var end := float(spec.get("frames", -1.0))
	if fps <= 0.0 or release < 1.0 or impact <= release + 0.5 or end <= impact + 0.5:
		return {}
	return {"fps": fps, "release": release, "impact": impact, "end": end}


func _sample_layers(frame: float, timing: Dictionary) -> bool:
	var fps: float = timing["fps"]
	var release: float = timing["release"]
	var impact: float = timing["impact"]
	var end: float = timing["end"]
	var d := _distance
	_charge = _native.call("sample_charge", frame, fps, release, impact, end, d)
	_motes = _native.call("sample_motes", frame, fps, release, impact, end, d)
	_bolt = _native.call("sample_bolt", frame, fps, release, impact, end, d)
	_wisps = _native.call("sample_wisps", frame, fps, release, impact, end, d)
	_embers = _native.call("sample_embers", frame, fps, release, impact, end, d)
	_smoke = _native.call("sample_smoke", frame, fps, release, impact, end, d)
	_launch = _native.call("sample_launch", frame, fps, release, impact, end, d)
	_floor_rings = _native.call("sample_floor", frame, fps, release, impact, end, d)
	_rings = _native.call("sample_rings", frame, fps, release, impact, end, d)
	_scorch = _native.call("sample_scorch", frame, fps, release, impact, end, d)
	_sparks = _native.call("sample_sparks", frame, fps, release, impact, end, d)
	_lights = _native.call("sample_lights", frame, fps, release, impact, end, d)
	return _charge.size() == CHARGE_RINGS * CHARGE_POINTS * 4 \
		and _motes.size() == MOTE_COUNT * 5 \
		and _bolt.size() == 2 * BOLT_COLUMNS * 4 \
		and _wisps.size() == WISP_COUNT * 5 \
		and _embers.size() == EMBER_COUNT * 5 \
		and _smoke.size() == SMOKE_COUNT * 5 \
		and _launch.size() == LAUNCH_COUNT * 5 \
		and _floor_rings.size() == FLOOR_RINGS * FLOOR_POINTS * 4 \
		and _rings.size() == IMPACT_RINGS * IMPACT_POINTS * 4 \
		and _scorch.size() == SCORCH_POINTS * 4 \
		and _sparks.size() == SPARK_COUNT * 5 \
		and _lights.size() == LIGHT_COUNT * 5


func _update_bolt(seconds: float, timing: Dictionary, frame: float) -> void:
	_bolt_root.position = _home
	_bolt_root.rotation = _angle
	_floor.position = _feet
	_contact.position = _target
	var span_frames := maxf(float(timing["impact"]) - float(timing["release"]), 0.001)
	var progress := clampf((frame - float(timing["release"])) / span_frames, 0.0, 1.0)
	var dissolve := clampf((frame - float(timing["impact"])) / maxf(float(timing["end"]) - float(timing["impact"]), 0.001), 0.0, 1.0)
	# The glow ramps in with the bolt and dissolves by the clip end.
	_intensity = clampf(minf(progress * 4.0, 1.0) * (1.0 - dissolve), 0.0, 1.0)
	var span := _distance + PAD * 2.0
	var height := FIELD_HEIGHT * _unit
	_field.position = Vector2(-PAD * _unit, -height * 0.5)
	_field.size = Vector2(span * _unit, height)
	var mat := _field.material as ShaderMaterial
	mat.set_shader_parameter("intensity", _intensity)
	mat.set_shader_parameter("time_seconds", seconds)
	mat.set_shader_parameter("start_fraction", PAD / span)
	mat.set_shader_parameter("head_fraction", (PAD + _distance * progress) / span)


func _apply_layers() -> void:
	# Smoke: dark normal-blend motes. Mobile skips every other one.
	for i in range(SMOKE_COUNT):
		var sprite: Sprite2D = _smoke_pool[i]
		if _mobile and i % 2 == 1:
			sprite.visible = false
			continue
		_mote(sprite, _smoke, i * 5, SMOKE, 0.0, 0.9, 1.0)
	# Bolt: halo strand (points BOLT_COLUMNS..) then the white core.
	_strand(_bolt_pool, 0, _bolt, BOLT_COLUMNS * 4, BOLT_COLUMNS, HOT, BOLT_WIDTH)
	_strand(_bolt_pool, BOLT_COLUMNS, _bolt, 0, BOLT_COLUMNS, CORE, BOLT_WIDTH)
	for i in range(WISP_COUNT):
		var wisp: Sprite2D = _wisp_pool[i]
		if _mobile and i % 2 == 1:
			wisp.visible = false
			continue
		_mote(wisp, _wisps, i * 5, EMBER, 0.6, 0.9, 1.0)
	for i in range(EMBER_COUNT):
		_mote(_ember_pool[i], _embers, i * 5, HOT, 1.0, EMBER_SATURATION, EMBER_SIZE_SCALE)
	for i in range(LAUNCH_COUNT):
		_shard(_launch_pool[i], _launch, i * 5, CORE, LAUNCH_WIDTH)
	for i in range(MOTE_COUNT):
		_mote(_mote_pool[i], _motes, i * 5, CORE, 0.7, MOTE_SATURATION, 1.0)
	for r in range(CHARGE_RINGS):
		var tint := HOT.lerp(CORE, float(r) / float(CHARGE_RINGS))
		_strand(_charge_pool, r * CHARGE_POINTS, _charge, r * CHARGE_POINTS * 4, CHARGE_POINTS, tint, 1.2)
	# Floor rings under the Pyro's feet.
	for r in range(FLOOR_RINGS):
		_strand(_floor_pool, r * FLOOR_POINTS, _floor_rings, r * FLOOR_POINTS * 4, FLOOR_POINTS, FLOOR_TINT, 1.0, true)
	# Scorch: a dark soft blob per ring point. The last point repeats the first, so skip it.
	for i in range(SCORCH_POINTS - 1):
		_blob(_scorch_pool[i], _scorch, i * 4, SCORCH_TINT)
	for r in range(IMPACT_RINGS):
		_strand(_ring_pool, r * IMPACT_POINTS, _rings, r * IMPACT_POINTS * 4, IMPACT_POINTS, HOT, 1.1, true)
	for i in range(SPARK_COUNT):
		_shard(_spark_pool[i], _sparks, i * 5, EMBER, SPARK_WIDTH)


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


# Additive for light layers. Normal blend for smoke and scorch, so they darken.
func _pool(parent: Node2D, count: int, additive: bool) -> Array[Sprite2D]:
	var pool: Array[Sprite2D] = []
	for i in range(count):
		var sprite := Sprite2D.new()
		sprite.texture = _glow
		if additive:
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


# Place one stretched glow between two points, for a streak.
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


# One sprite per point of a strand or closed ring. Packet points are (x, y, width, alpha).
# A stroke from a point packet (x, y, width, alpha), drawn as one stretched glow per
# segment between consecutive points, so the line stays continuous. Sprite i is the
# segment from point i to point i+1. A closed loop also joins the last point to the first.
func _strand(pool: Array[Sprite2D], start: int, data: PackedFloat32Array, offset: int, count: int, tint: Color, width_scale: float, closed: bool = false) -> void:
	var segments := count if closed else count - 1
	for i in range(count):
		var sprite: Sprite2D = pool[start + i]
		var k0 := offset + i * 4
		var k1 := offset + ((i + 1) % count) * 4
		if i >= segments or data.size() < offset + count * 4:
			sprite.visible = false
			continue
		var a := Vector2(data[k0], data[k0 + 1]) * _unit
		var b := Vector2(data[k1], data[k1 + 1]) * _unit
		var width := (data[k0 + 2] + data[k1 + 2]) * 0.5 * width_scale * _unit
		var alpha := (data[k0 + 3] + data[k1 + 3]) * 0.5
		_streak(sprite, a, b, maxf(width, 1.0), tint, alpha)


# Scorch point (x, y, width, alpha): a dark blob sized by its width.
func _blob(sprite: Sprite2D, data: PackedFloat32Array, k: int, tint: Color) -> void:
	if data.size() < k + 4:
		sprite.visible = false
		return
	var at := Vector2(data[k], data[k + 1]) * _unit
	var diameter := maxf(data[k + 2] * _unit * 10.0, 8.0 * _unit)
	_place(sprite, at, diameter, tint, data[k + 3])


# Shard packet (x, y, angle, length, alpha), drawn as a streak.
func _shard(sprite: Sprite2D, data: PackedFloat32Array, k: int, colour: Color, width: float) -> void:
	if data.size() < k + 5:
		sprite.visible = false
		return
	var base := Vector2(data[k], data[k + 1]) * _unit
	var dir := Vector2.from_angle(data[k + 2])
	var length := data[k + 3] * _unit
	if length <= 0.1:
		sprite.visible = false
		return
	_streak(sprite, base, base + dir * length, maxf(width * _unit, 1.0), colour, data[k + 4])


# Mote packet (x, y, alpha, size, hue). The hue is blended toward the base tint by `hue_mix`.
func _mote(sprite: Sprite2D, data: PackedFloat32Array, k: int, base: Color, hue_mix: float, saturation: float, size_scale: float) -> void:
	if data.size() < k + 5:
		sprite.visible = false
		return
	var alpha := data[k + 2]
	if alpha <= 0.01:
		sprite.visible = false
		return
	var radius := maxf(data[k + 3] * size_scale * _unit, 0.6)
	var hued := Color.from_hsv(fposmod(data[k + 4], 1.0), saturation, 1.0)
	var colour := base.lerp(hued, hue_mix)
	_place(sprite, Vector2(data[k], data[k + 1]) * _unit, radius * 2.0, colour, alpha)
