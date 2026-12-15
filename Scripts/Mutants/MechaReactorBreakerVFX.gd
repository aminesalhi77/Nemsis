extends Node2D
## Dedicated Mecha / attack_mecha Reactor Breaker presentation (PL8, canvas-free rebuild).
## Cosmetic only: no hits, colliders, rewards, saves or damage.
##
## The fist gathers reactor charge with crawling lightning. At travel start a launch ring
## opens and a cyan trail runs back from the fist. The punch lands on the target at impact,
## with heptagon contact rings, diamonds, impact arcs and sparks. Fist space is moved to the
## socket every frame. Contact space is rotated to the punch direction.
##
## Every layer is a pooled Sprite2D that shares one soft glow texture, on an additive
## material. Each frame the native samples place the sprites, so no draw_* call is used. The
## shock body is still the shader field. The native library samples every layer from the
## authored clip, so replaying or scrubbing the attack gives the same frame.

const ShockShader: Shader = preload("res://Assets/VFX/Shaders/MechaReactorBreaker.gdshader")
const NATIVE_CLASS := "NemsisMechaReactorBreaker"
const REQUIRED_METHODS := [
	"sample_charge", "sample_bolts", "sample_rings", "sample_trail", "sample_drive",
	"sample_contact_rings", "sample_diamonds", "sample_impact_arcs", "sample_sparks", "sample_lights",
]
const CHARGE_ARCS := 3
const CHARGE_POINTS := 24
const BOLT_COUNT := 8
const BOLT_POINTS := 6
const RING_COUNT := 3
const RING_POINTS := 33
const TRAIL_COUNT := 12
const DRIVE_ARCS := 3
const DRIVE_POINTS := 24
const CONTACT_RINGS := 3
const CONTACT_POINTS := 7
const DIAMOND_COUNT := 16
const IMPACT_ARCS := 3
const IMPACT_POINTS := 24
const SPARK_COUNT := 20
const LIGHT_COUNT := 3
const MAX_DISTANCE := 4900.0
const MIN_DISTANCE := 1.0
# Field padding in units, so the glow reaches a little past both ends of the punch.
const PAD := 12.0
const FIELD_HEIGHT := 56.0
const GLOW_SIZE := 64
const CORE := Color(0.85, 1.0, 1.0)
const CYAN := Color(0.4, 0.92, 1.0)
const DEEP := Color(0.25, 0.85, 1.0)
const SPARK := Color(0.82, 1.0, 1.0)
const DIAMOND_SATURATION := 0.3
# Diamond arms are stretched glows. Width is a fraction of the arm length.
const DIAMOND_WIDTH_FACTOR := 0.2
const DIAMOND_ACROSS := 0.33

var _native: RefCounted
var _unit := 1.0
# True before the authored contact frame. Pre-contact lights carry the "windup" tag.
var _pre_contact := false
var _home := Vector2.ZERO
var _target := Vector2.ZERO
var _angle := 0.0
# Home anchor for the launch ring. It stays on the ground while the fist moves.
var _launch := Vector2.ZERO
var _distance := MIN_DISTANCE
var _glow: Texture2D
var _additive: CanvasItemMaterial
var _launch_root: Node2D
var _fist_root: Node2D
var _field: ColorRect
var _contact: Node2D
var _ring_pool: Array[Sprite2D] = []
var _trail_pool: Array[Sprite2D] = []
var _drive_pool: Array[Sprite2D] = []
var _charge_pool: Array[Sprite2D] = []
var _bolt_pool: Array[Sprite2D] = []
var _contact_ring_pool: Array[Sprite2D] = []
var _impact_arc_pool: Array[Sprite2D] = []
var _diamond_pool: Array[Sprite2D] = []
var _spark_pool: Array[Sprite2D] = []
var _charge := PackedFloat32Array()
var _bolts := PackedFloat32Array()
var _rings := PackedFloat32Array()
var _trail := PackedFloat32Array()
var _drive := PackedFloat32Array()
var _contact_rings := PackedFloat32Array()
var _diamonds := PackedFloat32Array()
var _impact_arcs := PackedFloat32Array()
var _sparks := PackedFloat32Array()
var _lights := PackedFloat32Array()
var _intensity := 0.0


func initialize() -> bool:
	if not ClassDB.class_exists(NATIVE_CLASS) or not ClassDB.can_instantiate(NATIVE_CLASS):
		push_error("Mecha Reactor Breaker requires the updated native library. Rebuild and restart Godot.")
		return false
	for method: String in REQUIRED_METHODS:
		if not ClassDB.class_has_method(NATIVE_CLASS, method):
			push_error("Mecha Reactor Breaker native library is missing %s. Rebuild and restart Godot." % method)
			return false
	_native = ClassDB.instantiate(NATIVE_CLASS) as RefCounted
	if not is_instance_valid(_native):
		return false
	_glow = _make_glow_texture()
	_additive = CanvasItemMaterial.new()
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_launch_root = Node2D.new()
	_launch_root.name = "MechaLaunch"
	add_child(_launch_root)
	_fist_root = Node2D.new()
	_fist_root.name = "MechaFist"
	add_child(_fist_root)
	_field = ColorRect.new()
	_field.name = "MechaShockField"
	_field.color = Color(0.0, 0.0, 0.0, 0.0)
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var field_material := ShaderMaterial.new()
	field_material.shader = ShockShader
	_field.material = field_material
	_fist_root.add_child(_field)
	# The launch ring is drawn at the home anchor. The fist layers follow the punch.
	_ring_pool = _pool(_launch_root, RING_COUNT * RING_POINTS)
	# Draw order in fist space, back to front: trail, drive arcs, charge, bolts.
	_trail_pool = _pool(_fist_root, TRAIL_COUNT)
	_drive_pool = _pool(_fist_root, DRIVE_ARCS * DRIVE_POINTS)
	_charge_pool = _pool(_fist_root, CHARGE_ARCS * CHARGE_POINTS)
	_bolt_pool = _pool(_fist_root, BOLT_COUNT * BOLT_POINTS)
	_contact = Node2D.new()
	_contact.name = "MechaContact"
	add_child(_contact)
	# Contact order, back to front: contact rings, impact arcs, diamonds, sparks.
	_contact_ring_pool = _pool(_contact, CONTACT_RINGS * CONTACT_POINTS)
	_impact_arc_pool = _pool(_contact, IMPACT_ARCS * IMPACT_POINTS)
	_diamond_pool = _pool(_contact, 2 * DIAMOND_COUNT)
	_spark_pool = _pool(_contact, SPARK_COUNT)
	return true


## Sample every layer at the given clip time. `home` is the fist socket, `target` is the
## contact point, and `launch` is the home anchor for the launch ring. All are in the VFX
## canvas (AttackVFX passes them through to_local).
func sample(seconds: float, spec: Dictionary, home: Vector2, target: Vector2, launch: Vector2, unit: float, enabled: bool) -> void:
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
	_launch = launch
	_target = target
	_angle = delta.angle() if delta.length() > 0.001 else 0.0
	_distance = clampf(delta.length() / _unit, MIN_DISTANCE, MAX_DISTANCE)
	var frame := seconds * float(timing["fps"])
	_pre_contact = seconds < float(timing["impact"]) / float(timing["fps"])
	if not _sample_layers(frame, timing):
		hide()
		return
	show()
	_update_punch(seconds, timing, frame)
	_apply_layers()


## Warm-cyan lights for battle lighting: the fist charge, the trail glow at the fist, and the
## contact flash. Fist-space lights are rotated to the target here.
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
		var colour := Color.from_hsv(fposmod(_lights[k + 4], 1.0), 0.4, 1.0, clampf(strength, 0.0, 1.0))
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
	var launch := float(spec.get("travel_start", -1.0))
	var trail_start := float(spec.get("trail_start", -1.0))
	var trail_end := float(spec.get("trail_end", -1.0))
	var impact := float(spec.get("impact", -1.0))
	var end := float(spec.get("frames", -1.0))
	if fps <= 0.0 or launch < 1.0 or trail_start < 0.0 or trail_end <= trail_start:
		return {}
	if impact <= launch + 0.5 or end <= impact + 0.5:
		return {}
	return {"fps": fps, "launch": launch, "trail_start": trail_start, "trail_end": trail_end, "impact": impact, "end": end}


func _sample_layers(frame: float, timing: Dictionary) -> bool:
	var fps: float = timing["fps"]
	var launch: float = timing["launch"]
	var trail_start: float = timing["trail_start"]
	var trail_end: float = timing["trail_end"]
	var impact: float = timing["impact"]
	var end: float = timing["end"]
	var d := _distance
	_charge = _native.call("sample_charge", frame, fps, launch, trail_start, trail_end, impact, end, d)
	_bolts = _native.call("sample_bolts", frame, fps, launch, trail_start, trail_end, impact, end, d)
	_rings = _native.call("sample_rings", frame, fps, launch, trail_start, trail_end, impact, end, d)
	_trail = _native.call("sample_trail", frame, fps, launch, trail_start, trail_end, impact, end, d)
	_drive = _native.call("sample_drive", frame, fps, launch, trail_start, trail_end, impact, end, d)
	_contact_rings = _native.call("sample_contact_rings", frame, fps, launch, trail_start, trail_end, impact, end, d)
	_diamonds = _native.call("sample_diamonds", frame, fps, launch, trail_start, trail_end, impact, end, d)
	_impact_arcs = _native.call("sample_impact_arcs", frame, fps, launch, trail_start, trail_end, impact, end, d)
	_sparks = _native.call("sample_sparks", frame, fps, launch, trail_start, trail_end, impact, end, d)
	_lights = _native.call("sample_lights", frame, fps, launch, trail_start, trail_end, impact, end, d)
	return _charge.size() == CHARGE_ARCS * CHARGE_POINTS * 4 \
		and _bolts.size() == BOLT_COUNT * BOLT_POINTS * 4 \
		and _rings.size() == RING_COUNT * RING_POINTS * 4 \
		and _trail.size() == TRAIL_COUNT * 5 \
		and _drive.size() == DRIVE_ARCS * DRIVE_POINTS * 4 \
		and _contact_rings.size() == CONTACT_RINGS * CONTACT_POINTS * 4 \
		and _diamonds.size() == DIAMOND_COUNT * 5 \
		and _impact_arcs.size() == IMPACT_ARCS * IMPACT_POINTS * 4 \
		and _sparks.size() == SPARK_COUNT * 5 \
		and _lights.size() == LIGHT_COUNT * 5


func _update_punch(seconds: float, timing: Dictionary, frame: float) -> void:
	_launch_root.position = _launch
	_fist_root.position = _home
	_fist_root.rotation = _angle
	_contact.position = _target
	_contact.rotation = _angle
	var span_frames := maxf(float(timing["impact"]) - float(timing["launch"]), 0.001)
	var progress := clampf((frame - float(timing["launch"])) / span_frames, 0.0, 1.0)
	var dissolve := clampf((frame - float(timing["impact"])) / maxf(float(timing["end"]) - float(timing["impact"]), 0.001), 0.0, 1.0)
	# The shock ramps in as the punch leaves, and dissolves by the clip end.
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


## Sprite placement for every layer.
func _apply_layers() -> void:
	for r in range(RING_COUNT):
		_strand(_ring_pool, r * RING_POINTS, _rings, r * RING_POINTS * 4, RING_POINTS, DEEP, 1.0, 1.0, true)
	for i in range(TRAIL_COUNT):
		_shard(_trail_pool[i], _trail, i * 5, DEEP, 1.6)
	for a in range(DRIVE_ARCS):
		_strand(_drive_pool, a * DRIVE_POINTS, _drive, a * DRIVE_POINTS * 4, DRIVE_POINTS, CYAN, 1.0, 1.0)
	for a in range(CHARGE_ARCS):
		var tint := DEEP.lerp(CORE, float(a) / float(CHARGE_ARCS))
		_strand(_charge_pool, a * CHARGE_POINTS, _charge, a * CHARGE_POINTS * 4, CHARGE_POINTS, tint, 1.2, 1.0)
	for b in range(BOLT_COUNT):
		_strand(_bolt_pool, b * BOLT_POINTS, _bolts, b * BOLT_POINTS * 4, BOLT_POINTS, SPARK, 0.6, 1.0)
	for r in range(CONTACT_RINGS):
		_strand(_contact_ring_pool, r * CONTACT_POINTS, _contact_rings, r * CONTACT_POINTS * 4, CONTACT_POINTS, CYAN, 1.1, 1.0)
	for a in range(IMPACT_ARCS):
		_strand(_impact_arc_pool, a * IMPACT_POINTS, _impact_arcs, a * IMPACT_POINTS * 4, IMPACT_POINTS, CORE, 1.1, 1.0)
	for i in range(DIAMOND_COUNT):
		_apply_diamond(i)
	for i in range(SPARK_COUNT):
		_shard(_spark_pool[i], _sparks, i * 5, SPARK, 1.6)


# One diamond as two crossed streaks, oriented along its radius.
func _apply_diamond(i: int) -> void:
	var along_sprite: Sprite2D = _diamond_pool[i * 2]
	var across_sprite: Sprite2D = _diamond_pool[i * 2 + 1]
	var k := i * 5
	if _diamonds.size() < k + 5 or _diamonds[k + 2] <= 0.01:
		along_sprite.visible = false
		across_sprite.visible = false
		return
	var centre := Vector2(_diamonds[k], _diamonds[k + 1]) * _unit
	var along := Vector2.from_angle(centre.angle()) * maxf(_diamonds[k + 3] * _unit, 0.8)
	var across := along.orthogonal() * DIAMOND_ACROSS
	var colour := Color.from_hsv(fposmod(_diamonds[k + 4], 1.0), DIAMOND_SATURATION, 1.0)
	var alpha := clampf(_diamonds[k + 2], 0.0, 1.0)
	var width := maxf(along.length() * DIAMOND_WIDTH_FACTOR, 0.4)
	_streak(along_sprite, centre - along, centre + along, width, colour, alpha)
	_streak(across_sprite, centre - across, centre + across, width, colour, alpha)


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


# Every Mecha layer is a light, so every pooled sprite is additive.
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


# One sprite per point of an open strand. Packet points are (x, y, width, alpha).
# A stroke from a point packet (x, y, width, alpha), drawn as one stretched glow per
# segment between consecutive points, so the line stays continuous. Sprite i is the
# segment from point i to point i+1. A closed loop also joins the last point to the first.
func _strand(pool: Array[Sprite2D], start: int, data: PackedFloat32Array, offset: int, count: int, tint: Color, width_scale: float, alpha_scale: float, closed: bool = false) -> void:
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
		var alpha := (data[k0 + 3] + data[k1 + 3]) * 0.5 * alpha_scale
		_streak(sprite, a, b, maxf(width, 1.0), tint, alpha)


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
