extends Node2D
## Dedicated Aqua / attack_aqua Tidal Surge presentation (PL5, canvas-free rebuild).
## Cosmetic only: no hits, colliders, rewards, saves or damage.
##
## The orb gathers charge, then a torrent leaves the orb and travels toward the
## target. The surge space is rotated to face the target, so a torrent aimed
## high, low or across the field reads correctly. The floor ripples stay under the
## Aqua's feet, and the splash and impact rings stay at the contact point, unrotated.
##
## Every layer is a pooled Sprite2D that shares one soft glow texture. Light layers use an
## additive material and the water body uses a normal blend, so it reads as a dark mass.
## Each frame the native samples place the sprites, so no draw_* call is used. The torrent
## body is still the shader field. The native library samples every layer from the
## authored clip, so replaying or scrubbing the attack gives the same frame.
##
## Coordinate spaces match aqua_tidal_surge.h: surge space has its origin at the
## orb socket, +x toward the target. Floor space is at the Aqua's feet. Contact space
## is at the target.

const SurgeShader: Shader = preload("res://Assets/VFX/Shaders/AquaTidalSurge.gdshader")
const NATIVE_CLASS := "NemsisAquaTidalSurge"
const REQUIRED_METHODS := [
	"sample_charge", "sample_orbit", "sample_body", "sample_crests", "sample_foam",
	"sample_droplets", "sample_bubbles", "sample_ripples", "sample_splash",
	"sample_rings", "sample_lights",
]
const CHARGE_RINGS := 3
const CHARGE_POINTS := 24
const ORBIT_COUNT := 8
const BODY_COLUMNS := 25
const CREST_LINES := 3
const CREST_POINTS := 13
const FOAM_COUNT := 24
const DROPLET_COUNT := 16
const BUBBLE_COUNT := 14
const RIPPLE_RINGS := 3
const RIPPLE_POINTS := 33
const SPLASH_COUNT := 22
const IMPACT_RINGS := 2
const IMPACT_POINTS := 32
const LIGHT_COUNT := 3
const MAX_DISTANCE := 4900.0
const MIN_DISTANCE := 1.0
# Field padding in units, so the glow reaches a little past both ends of the torrent.
const PAD := 14.0
const FIELD_HEIGHT := 60.0
const GLOW_SIZE := 64
const CORE := Color(0.62, 0.95, 1.0)
const DEEP := Color(0.1, 0.46, 0.7)
const FOAM_TINT := Color(0.9, 1.0, 1.0)
const RIPPLE_TINT := Color(0.5, 0.88, 1.0)
const PARTICLE_SATURATION := 0.45
# Body: each column is a stretched normal-blend glow, sized from the column spacing.
const BODY_ALPHA := 0.6
const BODY_WIDTH_FACTOR := 1.0
const MIN_BODY_WIDTH := 2.0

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
var _glow: Texture2D
var _additive: CanvasItemMaterial
var _surge: Node2D
var _field: ColorRect
var _floor: Node2D
var _contact: Node2D
var _body_pool: Array[Sprite2D] = []
var _edge_pool: Array[Sprite2D] = []
var _crest_pool: Array[Sprite2D] = []
var _foam_pool: Array[Sprite2D] = []
var _droplet_pool: Array[Sprite2D] = []
var _bubble_pool: Array[Sprite2D] = []
var _orbit_pool: Array[Sprite2D] = []
var _charge_pool: Array[Sprite2D] = []
var _ripple_pool: Array[Sprite2D] = []
var _ring_pool: Array[Sprite2D] = []
var _splash_pool: Array[Sprite2D] = []
var _charge := PackedFloat32Array()
var _orbit := PackedFloat32Array()
var _body := PackedFloat32Array()
var _crests := PackedFloat32Array()
var _foam := PackedFloat32Array()
var _droplets := PackedFloat32Array()
var _bubbles := PackedFloat32Array()
var _ripples := PackedFloat32Array()
var _splash := PackedFloat32Array()
var _rings := PackedFloat32Array()
var _lights := PackedFloat32Array()
var _intensity := 0.0


func initialize() -> bool:
	if not ClassDB.class_exists(NATIVE_CLASS) or not ClassDB.can_instantiate(NATIVE_CLASS):
		push_error("Aqua Tidal Surge requires the updated native library. Rebuild and restart Godot.")
		return false
	for method: String in REQUIRED_METHODS:
		if not ClassDB.class_has_method(NATIVE_CLASS, method):
			push_error("Aqua Tidal Surge native library is missing %s. Rebuild and restart Godot." % method)
			return false
	_native = ClassDB.instantiate(NATIVE_CLASS) as RefCounted
	if not is_instance_valid(_native):
		return false
	_mobile = OS.has_feature("mobile")
	_glow = _make_glow_texture()
	_additive = CanvasItemMaterial.new()
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_surge = Node2D.new()
	_surge.name = "AquaSurge"
	add_child(_surge)
	_field = ColorRect.new()
	_field.name = "AquaSurgeField"
	_field.color = Color(0.0, 0.0, 0.0, 0.0)
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var field_material := ShaderMaterial.new()
	field_material.shader = SurgeShader
	_field.material = field_material
	_surge.add_child(_field)
	# Draw order in surge space, back to front: body, edges, crests, foam, droplets,
	# bubbles, orbit, charge. Body uses the normal blend so it reads as a dark mass.
	_body_pool = _pool(_surge, BODY_COLUMNS, false)
	_edge_pool = _pool(_surge, 2 * BODY_COLUMNS, true)
	_crest_pool = _pool(_surge, CREST_LINES * CREST_POINTS, true)
	_foam_pool = _pool(_surge, FOAM_COUNT, true)
	_droplet_pool = _pool(_surge, DROPLET_COUNT, true)
	_bubble_pool = _pool(_surge, BUBBLE_COUNT, true)
	_orbit_pool = _pool(_surge, ORBIT_COUNT, true)
	_charge_pool = _pool(_surge, CHARGE_RINGS * CHARGE_POINTS, true)
	_floor = Node2D.new()
	_floor.name = "AquaFloor"
	add_child(_floor)
	_ripple_pool = _pool(_floor, RIPPLE_RINGS * RIPPLE_POINTS, true)
	_contact = Node2D.new()
	_contact.name = "AquaContact"
	add_child(_contact)
	_ring_pool = _pool(_contact, IMPACT_RINGS * IMPACT_POINTS, true)
	_splash_pool = _pool(_contact, SPLASH_COUNT, true)
	return true


## Sample every layer at the given clip time. Home and target are in the same VFX
## canvas as the composer's commands (AttackVFX passes them through to_local).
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
	_update_surge(seconds, timing, frame)
	_apply_layers()


## Warm-to-cool lights for battle lighting: the torrent front, the contact flash and a
## soft pool mid-body. Surge-space lights are rotated to the target direction here.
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
		var colour := Color.from_hsv(fposmod(_lights[k + 4], 1.0), 0.45, 1.0, clampf(strength, 0.0, 1.0))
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
	_orbit = _native.call("sample_orbit", frame, fps, release, impact, end, d)
	_body = _native.call("sample_body", frame, fps, release, impact, end, d)
	_crests = _native.call("sample_crests", frame, fps, release, impact, end, d)
	_foam = _native.call("sample_foam", frame, fps, release, impact, end, d)
	_droplets = _native.call("sample_droplets", frame, fps, release, impact, end, d)
	_bubbles = _native.call("sample_bubbles", frame, fps, release, impact, end, d)
	_ripples = _native.call("sample_ripples", frame, fps, release, impact, end, d)
	_splash = _native.call("sample_splash", frame, fps, release, impact, end, d)
	_rings = _native.call("sample_rings", frame, fps, release, impact, end, d)
	_lights = _native.call("sample_lights", frame, fps, release, impact, end, d)
	return _charge.size() == CHARGE_RINGS * CHARGE_POINTS * 4 \
		and _orbit.size() == ORBIT_COUNT * 5 \
		and _body.size() == 2 * BODY_COLUMNS * 4 \
		and _crests.size() == CREST_LINES * CREST_POINTS * 4 \
		and _foam.size() == FOAM_COUNT * 5 \
		and _droplets.size() == DROPLET_COUNT * 5 \
		and _bubbles.size() == BUBBLE_COUNT * 5 \
		and _ripples.size() == RIPPLE_RINGS * RIPPLE_POINTS * 4 \
		and _splash.size() == SPLASH_COUNT * 5 \
		and _rings.size() == IMPACT_RINGS * IMPACT_POINTS * 4 \
		and _lights.size() == LIGHT_COUNT * 5


func _update_surge(seconds: float, timing: Dictionary, frame: float) -> void:
	_surge.position = _home
	_surge.rotation = _angle
	_floor.position = _feet
	_contact.position = _target
	var span_frames := maxf(float(timing["impact"]) - float(timing["release"]), 0.001)
	var progress := clampf((frame - float(timing["release"])) / span_frames, 0.0, 1.0)
	var dissolve := clampf((frame - float(timing["impact"])) / maxf(float(timing["end"]) - float(timing["impact"]), 0.001), 0.0, 1.0)
	# The glow ramps in with the torrent and dissolves by the clip end.
	_intensity = clampf(minf(progress * 3.0, 1.0) * (1.0 - dissolve), 0.0, 1.0)
	var span := _distance + PAD * 2.0
	var height := FIELD_HEIGHT * _unit
	_field.position = Vector2(-PAD * _unit, -height * 0.5)
	_field.size = Vector2(span * _unit, height)
	var mat := _field.material as ShaderMaterial
	mat.set_shader_parameter("intensity", _intensity)
	mat.set_shader_parameter("time_seconds", seconds)
	mat.set_shader_parameter("start_fraction", PAD / span)
	mat.set_shader_parameter("front_fraction", (PAD + _distance * progress) / span)


## Sprite placement for every layer. Mobile skips every other foam, bubble and body
## column, as the old canvas layers did.
func _apply_layers() -> void:
	_apply_body()
	_strand(_edge_pool, 0, _body, 0, BODY_COLUMNS, CORE, 1.0, 1.0)
	_strand(_edge_pool, BODY_COLUMNS, _body, BODY_COLUMNS * 4, BODY_COLUMNS, CORE, 0.8, 0.9)
	for l in range(CREST_LINES):
		_strand(_crest_pool, l * CREST_POINTS, _crests, l * CREST_POINTS * 4, CREST_POINTS, FOAM_TINT, 1.0, 1.0)
	var foam_step := 2 if _mobile else 1
	for i in range(FOAM_COUNT):
		var foam: Sprite2D = _foam_pool[i]
		if i % foam_step != 0:
			foam.visible = false
			continue
		_mote(foam, _foam, i * 5, FOAM_TINT, 0.0, PARTICLE_SATURATION, 1.0)
	for i in range(DROPLET_COUNT):
		_shard(_droplet_pool[i], _droplets, i * 5, CORE, 1.4)
	var bubble_step := 2 if _mobile else 1
	for i in range(BUBBLE_COUNT):
		var bubble: Sprite2D = _bubble_pool[i]
		if i % bubble_step != 0:
			bubble.visible = false
			continue
		_mote(bubble, _bubbles, i * 5, CORE, 0.6, PARTICLE_SATURATION, 1.0)
	for i in range(ORBIT_COUNT):
		_mote(_orbit_pool[i], _orbit, i * 5, CORE, 0.0, PARTICLE_SATURATION, 1.0)
	for r in range(CHARGE_RINGS):
		var tint := CORE.lerp(FOAM_TINT, float(r) / float(CHARGE_RINGS))
		_strand(_charge_pool, r * CHARGE_POINTS, _charge, r * CHARGE_POINTS * 4, CHARGE_POINTS, tint, 1.2, 1.0)
	# Floor ripples under the Aqua's feet, then the impact rings and splash at the contact.
	for r in range(RIPPLE_RINGS):
		_strand(_ripple_pool, r * RIPPLE_POINTS, _ripples, r * RIPPLE_POINTS * 4, RIPPLE_POINTS, RIPPLE_TINT, 1.0, 1.0, true)
	for r in range(IMPACT_RINGS):
		_strand(_ring_pool, r * IMPACT_POINTS, _rings, r * IMPACT_POINTS * 4, IMPACT_POINTS, CORE, 1.1, 1.0, true)
	for i in range(SPLASH_COUNT):
		_shard(_splash_pool[i], _splash, i * 5, FOAM_TINT, 1.6)


# Body: one stretched normal-blend glow per column, from the upper edge point to the
# lower edge point. The width comes from the column spacing, so neighbours overlap.
func _apply_body() -> void:
	var ok := _body.size() >= 2 * BODY_COLUMNS * 4
	var spacing := 0.0
	if ok:
		spacing = absf(_body[(BODY_COLUMNS - 1) * 4] - _body[0]) * _unit / float(BODY_COLUMNS - 1)
	var width := maxf(spacing * BODY_WIDTH_FACTOR, MIN_BODY_WIDTH * _unit)
	for i in range(BODY_COLUMNS):
		var sprite: Sprite2D = _body_pool[i]
		if not ok:
			sprite.visible = false
			continue
		var up := i * 4
		var low := (BODY_COLUMNS + i) * 4
		var from := Vector2(_body[up], _body[up + 1]) * _unit
		var to := Vector2(_body[low], _body[low + 1]) * _unit
		var alpha := clampf((_body[up + 3] + _body[low + 3]) * 0.5 * BODY_ALPHA, 0.0, 1.0)
		_streak(sprite, from, to, width, DEEP, alpha)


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


# Additive for light layers. Normal blend for the body, so it darkens.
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
