extends Node2D
## Umbra / attack_umbra Abyssal Maw presentation (PL9b: demon sigil, no canvas draw calls).
## Cosmetic only: no hits, colliders, rewards, saves or damage.
##
## Every layer is a pooled Sprite2D that shares one soft glow texture and one additive
## material. Each frame the native samples place the sprites, so no draw_* call is used. The
## surge band is still the shader field. Over the mouth, a pentagram and two red eyes build
## during the gather and flare at release, then fade. The sigil sits in an unrotated root,
## so it faces the viewer and does not turn with the attack. The clock sets everything, so
## scrubbing gives the same frame.

const SurgeShader: Shader = preload("res://Assets/VFX/Shaders/UmbraAbyssalMaw.gdshader")
const NATIVE_CLASS := "NemsisUmbraAbyssalMaw"
const REQUIRED_METHODS := [
	"sample_charge", "sample_motes", "sample_floor", "sample_surge", "sample_jaws",
	"sample_maw_motes", "sample_impact_arcs", "sample_rays", "sample_lights",
]
const CHARGE_ARCS := 3
const CHARGE_POINTS := 24
const MOTE_COUNT := 12
const FLOOR_RINGS := 3
const RING_POINTS := 33
const SURGE_STRANDS := 2
const SURGE_POINTS := 25
const JAW_COUNT := 2
const JAW_POINTS := 13
const MAW_COUNT := 14
const IMPACT_ARCS := 3
const IMPACT_POINTS := 24
const RAY_COUNT := 18
const LIGHT_COUNT := 3
const MAX_DISTANCE := 4900.0
const MIN_DISTANCE := 1.0
# Field padding in units, so the band reaches a little past both ends of the surge.
const PAD := 12.0
const FIELD_HEIGHT := 60.0
const SURGE_TAIL := 0.18
# Sigil: pentagram edges, circle ring, eyes. The gather starts at frame 3, as in the native clock.
const SIGIL_EDGE_POINTS := 8
const SIGIL_RING_POINTS := 24
const SIGIL_FADE := 0.25
const GATHER_FRAME := 3.0
const GLOW_SIZE := 64
const CRIMSON := Color(0.78, 0.04, 0.10)
const BLOOD := Color(0.95, 0.12, 0.14)
const EYE := Color(1.0, 0.16, 0.10)
const MOTE_WIDTH := 1.6

var _native: RefCounted
var _unit := 1.0
var _home := Vector2.ZERO
var _feet := Vector2.ZERO
var _target := Vector2.ZERO
var _angle := 0.0
var _distance := MIN_DISTANCE
var _pre_contact := false
var _sigil_root: Node2D
var _mouth_root: Node2D
var _floor_root: Node2D
var _contact_root: Node2D
var _field: ColorRect
var _glow: Texture2D
var _additive: CanvasItemMaterial
var _floor_pool: Array[Sprite2D] = []
var _sigil_edge_pool: Array[Sprite2D] = []
var _sigil_ring_pool: Array[Sprite2D] = []
var _eye_pool: Array[Sprite2D] = []
var _mote_pool: Array[Sprite2D] = []
var _charge_pool: Array[Sprite2D] = []
var _surge_pool: Array[Sprite2D] = []
var _jaw_pool: Array[Sprite2D] = []
var _maw_pool: Array[Sprite2D] = []
var _impact_pool: Array[Sprite2D] = []
var _ray_pool: Array[Sprite2D] = []
var _charge := PackedFloat32Array()
var _motes := PackedFloat32Array()
var _floor := PackedFloat32Array()
var _surge := PackedFloat32Array()
var _jaws := PackedFloat32Array()
var _maw := PackedFloat32Array()
var _impact := PackedFloat32Array()
var _rays := PackedFloat32Array()
var _lights := PackedFloat32Array()


func initialize() -> bool:
	if not ClassDB.class_exists(NATIVE_CLASS) or not ClassDB.can_instantiate(NATIVE_CLASS):
		push_error("Umbra Abyssal Maw requires the updated native library. Rebuild and restart Godot.")
		return false
	for method: String in REQUIRED_METHODS:
		if not ClassDB.class_has_method(NATIVE_CLASS, method):
			push_error("Umbra Abyssal Maw native library is missing %s. Rebuild and restart Godot." % method)
			return false
	_native = ClassDB.instantiate(NATIVE_CLASS) as RefCounted
	if not is_instance_valid(_native):
		return false
	_glow = _make_glow_texture()
	_additive = CanvasItemMaterial.new()
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	# Draw order, back to front: floor, sigil, mouth (surge, charge, motes, jaws, maw), contact.
	_floor_root = Node2D.new()
	_floor_root.name = "UmbraFloor"
	add_child(_floor_root)
	_floor_pool = _pool(_floor_root, FLOOR_RINGS * RING_POINTS)
	_sigil_root = Node2D.new()
	_sigil_root.name = "UmbraSigil"
	add_child(_sigil_root)
	_sigil_edge_pool = _pool(_sigil_root, 5 * SIGIL_EDGE_POINTS)
	_sigil_ring_pool = _pool(_sigil_root, SIGIL_RING_POINTS)
	_eye_pool = _pool(_sigil_root, 2)
	_mouth_root = Node2D.new()
	_mouth_root.name = "UmbraMouth"
	add_child(_mouth_root)
	_field = ColorRect.new()
	_field.name = "UmbraSurgeField"
	_field.color = Color(0.0, 0.0, 0.0, 0.0)
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var field_material := ShaderMaterial.new()
	field_material.shader = SurgeShader
	_field.material = field_material
	_mouth_root.add_child(_field)
	_mote_pool = _pool(_mouth_root, MOTE_COUNT)
	_charge_pool = _pool(_mouth_root, CHARGE_ARCS * CHARGE_POINTS)
	_surge_pool = _pool(_mouth_root, SURGE_STRANDS * SURGE_POINTS)
	_jaw_pool = _pool(_mouth_root, JAW_COUNT * JAW_POINTS)
	_maw_pool = _pool(_mouth_root, MAW_COUNT)
	_contact_root = Node2D.new()
	_contact_root.name = "UmbraContact"
	add_child(_contact_root)
	_impact_pool = _pool(_contact_root, IMPACT_ARCS * IMPACT_POINTS)
	_ray_pool = _pool(_contact_root, RAY_COUNT)
	return true


## Sample every layer at the given clip time. `home` is the torso socket (mouth), `target`
## is the contact point, and `feet` is the attacker's ground point for the floor. All are in
## the VFX canvas (AttackVFX passes them through to_local).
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
	_update_punch(seconds, timing)
	_update_sigil(seconds, timing)
	_apply_layers(seconds)


## Devil lights for battle lighting: the mouth while it gathers, the surge head,
## and the contact flash. Mouth-space lights are rotated to the attack direction here.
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
		var colour := _devil_hue(_lights[k + 4])
		colour.a = clampf(strength, 0.0, 1.0)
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
	var sustain := float(spec.get("sustain_end", impact))
	var end := float(spec.get("frames", -1.0))
	if fps <= 0.0 or release < 1.0:
		return {}
	if impact <= release + 0.5 or sustain < impact or end <= impact + 0.5:
		return {}
	return {"fps": fps, "release": release, "impact": impact, "sustain_end": sustain, "end": end}


func _sample_layers(frame: float, timing: Dictionary) -> bool:
	var fps: float = timing["fps"]
	var release: float = timing["release"]
	var impact: float = timing["impact"]
	var sustain: float = timing["sustain_end"]
	var end: float = timing["end"]
	var d := _distance
	_charge = _native.call("sample_charge", frame, fps, release, impact, sustain, end, d)
	_motes = _native.call("sample_motes", frame, fps, release, impact, sustain, end, d)
	_floor = _native.call("sample_floor", frame, fps, release, impact, sustain, end, d)
	_surge = _native.call("sample_surge", frame, fps, release, impact, sustain, end, d)
	_jaws = _native.call("sample_jaws", frame, fps, release, impact, sustain, end, d)
	_maw = _native.call("sample_maw_motes", frame, fps, release, impact, sustain, end, d)
	_impact = _native.call("sample_impact_arcs", frame, fps, release, impact, sustain, end, d)
	_rays = _native.call("sample_rays", frame, fps, release, impact, sustain, end, d)
	_lights = _native.call("sample_lights", frame, fps, release, impact, sustain, end, d)
	return _charge.size() == CHARGE_ARCS * CHARGE_POINTS * 4 \
		and _motes.size() == MOTE_COUNT * 5 \
		and _floor.size() == FLOOR_RINGS * RING_POINTS * 4 \
		and _surge.size() == SURGE_STRANDS * SURGE_POINTS * 4 \
		and _jaws.size() == JAW_COUNT * JAW_POINTS * 4 \
		and _maw.size() == MAW_COUNT * 5 \
		and _impact.size() == IMPACT_ARCS * IMPACT_POINTS * 4 \
		and _rays.size() == RAY_COUNT * 5 \
		and _lights.size() == LIGHT_COUNT * 5


func _update_punch(seconds: float, timing: Dictionary) -> void:
	_mouth_root.position = _home
	_mouth_root.rotation = _angle
	_sigil_root.position = _home
	_floor_root.position = _feet
	_contact_root.position = _target
	var release_t: float = float(timing["release"]) / float(timing["fps"])
	var impact_t: float = float(timing["impact"]) / float(timing["fps"])
	var until: float = float(timing["sustain_end"]) / float(timing["fps"])
	var reach := clampf((seconds - release_t) / maxf(impact_t - release_t, 0.001), 0.0, 1.0)
	var fade := 0.0
	if seconds >= release_t:
		fade = clampf((until + SURGE_TAIL - seconds) / SURGE_TAIL, 0.0, 1.0)
	var span := _distance + PAD * 2.0
	var height := FIELD_HEIGHT * _unit
	_field.position = Vector2(-PAD * _unit, -height * 0.5)
	_field.size = Vector2(span * _unit, height)
	var mat := _field.material as ShaderMaterial
	mat.set_shader_parameter("intensity", fade * clampf((seconds - release_t) * 6.0, 0.0, 1.0))
	mat.set_shader_parameter("time_seconds", seconds)
	mat.set_shader_parameter("start_fraction", PAD / span)
	mat.set_shader_parameter("head_fraction", (PAD + _distance * reach) / span)


# Pentagram and eyes over the mouth. Built from the clock alone, so it is scrub-safe.
func _update_sigil(seconds: float, timing: Dictionary) -> void:
	var fps: float = timing["fps"]
	var release_t: float = float(timing["release"]) / fps
	var gather_t: float = GATHER_FRAME / fps
	var build := clampf((seconds - gather_t) / maxf(release_t - gather_t, 0.001), 0.0, 1.0)
	var after := 1.0
	if seconds >= release_t:
		after = clampf(1.0 - (seconds - release_t) / SIGIL_FADE, 0.0, 1.0)
	var flicker := 0.85 + 0.15 * sin(seconds * 37.0)
	var alpha := build * after * flicker
	var radius := (18.0 + 26.0 * build) * _unit * (1.0 + 0.25 * (1.0 - after))
	var spin := seconds * 0.9
	var vertices: Array[Vector2] = []
	for k in range(5):
		vertices.append(Vector2.from_angle(-PI * 0.5 + spin + float(k) * TAU / 5.0) * radius)
	var dot := maxf(4.0 * _unit, 2.0)
	var edge := 0
	# A pentagram links each vertex to the one two steps round.
	for k in range(5):
		var a: Vector2 = vertices[k]
		var b: Vector2 = vertices[(k + 2) % 5]
		for s in range(SIGIL_EDGE_POINTS):
			var t := float(s) / float(SIGIL_EDGE_POINTS - 1)
			_place(_sigil_edge_pool[edge], a.lerp(b, t), dot, 0.0, CRIMSON.lerp(BLOOD, t), alpha)
			edge += 1
	for r in range(SIGIL_RING_POINTS):
		var angle := float(r) * TAU / float(SIGIL_RING_POINTS) + spin * 0.5
		_place(_sigil_ring_pool[r], Vector2.from_angle(angle) * radius * 1.12, dot * 0.7, 0.0, CRIMSON, alpha * 0.8)
	# Eyes: dim while building, flaring at release.
	var flash := clampf(1.0 - absf(seconds - release_t) / 0.12, 0.0, 1.0)
	var eye_alpha := clampf(0.25 * build + flash * 0.9, 0.0, 1.0) * flicker * after
	var eye_size := (8.0 + 10.0 * build + 14.0 * flash) * _unit
	_place(_eye_pool[0], Vector2(-7.0, 0.0) * _unit, eye_size, 0.0, EYE, eye_alpha)
	_place(_eye_pool[1], Vector2(7.0, 0.0) * _unit, eye_size, 0.0, EYE, eye_alpha)


func _apply_layers(seconds: float) -> void:
	for r in range(FLOOR_RINGS):
		_strand(_floor_pool, r * RING_POINTS, _floor, r * RING_POINTS * 4, RING_POINTS, CRIMSON, 1.0)
	for i in range(MOTE_COUNT):
		_shard(_mote_pool[i], _motes, i * 5)
	for a in range(CHARGE_ARCS):
		var tint := CRIMSON.lerp(BLOOD, float(a) / float(CHARGE_ARCS))
		_strand(_charge_pool, a * CHARGE_POINTS, _charge, a * CHARGE_POINTS * 4, CHARGE_POINTS, tint, 1.0)
	for k in range(SURGE_STRANDS):
		_strand(_surge_pool, k * SURGE_POINTS, _surge, k * SURGE_POINTS * 4, SURGE_POINTS, CRIMSON, 1.2)
	for j in range(JAW_COUNT):
		_strand(_jaw_pool, j * JAW_POINTS, _jaws, j * JAW_POINTS * 4, JAW_POINTS, BLOOD, 1.0)
	for i in range(MAW_COUNT):
		_particle(_maw_pool[i], _maw, i * 5)
	for a in range(IMPACT_ARCS):
		_strand(_impact_pool, a * IMPACT_POINTS, _impact, a * IMPACT_POINTS * 4, IMPACT_POINTS, EYE, 1.0)
	for i in range(RAY_COUNT):
		_particle(_ray_pool[i], _rays, i * 5)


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
func _place(sprite: Sprite2D, at: Vector2, diameter: float, angle: float, colour: Color, alpha: float) -> void:
	if alpha <= 0.01 or diameter <= 0.05:
		sprite.visible = false
		return
	sprite.visible = true
	sprite.position = at
	sprite.rotation = angle
	sprite.scale = Vector2.ONE * (diameter / float(GLOW_SIZE))
	sprite.modulate = Color(colour.r, colour.g, colour.b, clampf(alpha, 0.0, 1.0))


# Place one stretched glow between two points, for a streak or shard.
func _place_streak(sprite: Sprite2D, from: Vector2, to: Vector2, width: float, colour: Color, alpha: float) -> void:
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


# One sprite per point of a strand or ring. Packet points are (x, y, width, alpha).
func _strand(pool: Array[Sprite2D], start: int, data: PackedFloat32Array, offset: int, count: int, tint: Color, width_scale: float) -> void:
	for i in range(count):
		var sprite: Sprite2D = pool[start + i]
		var k := offset + i * 4
		if data.size() < k + 4:
			sprite.visible = false
			continue
		var at := Vector2(data[k], data[k + 1]) * _unit
		var diameter := maxf(data[k + 2] * width_scale * _unit * 5.0, 2.0)
		_place(sprite, at, diameter, 0.0, tint, data[k + 3])


# Shard packet: (x, y, angle, length, alpha).
func _shard(sprite: Sprite2D, data: PackedFloat32Array, k: int) -> void:
	if data.size() < k + 5:
		sprite.visible = false
		return
	var base := Vector2(data[k], data[k + 1]) * _unit
	var dir := Vector2.from_angle(data[k + 2])
	var length := data[k + 3] * _unit
	_place_streak(sprite, base, base + dir * length, maxf(MOTE_WIDTH * _unit, 1.0), BLOOD, data[k + 4])


# Particle packet: (x, y, alpha, size, hue). Oriented along its radius, so it reads as a shard.
func _particle(sprite: Sprite2D, data: PackedFloat32Array, k: int) -> void:
	if data.size() < k + 5:
		sprite.visible = false
		return
	var centre := Vector2(data[k], data[k + 1]) * _unit
	var dir := Vector2.from_angle(centre.angle())
	var half := maxf(data[k + 3] * _unit, 0.8)
	_place_streak(sprite, centre - dir * half, centre + dir * half, maxf(half * 0.7, 0.8), _devil_hue(data[k + 4]), data[k + 2])


# Crimson to blood-red, with a little hue spread from the sample.
func _devil_hue(hue: float) -> Color:
	return Color.from_hsv(fposmod(0.97 + 0.06 * hue, 1.0), 0.92, 1.0)
