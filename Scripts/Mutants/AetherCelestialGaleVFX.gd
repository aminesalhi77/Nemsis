extends Node2D
## Dedicated Aether / attack_aether Celestial Gale presentation (PL7, canvas-free rebuild).
## Cosmetic only: no hits, colliders, rewards, saves or damage.
##
## The torso gathers a pale charge, then a celestial gale of wind ribbons leaves the chest
## and sweeps toward the target. Gale space is rotated to face the target, so a gale aimed
## high, low or across the field reads correctly. The floor halo stays under the Aether's
## feet, and the impact arcs and contact burst stay at the contact point, unrotated.
##
## Every layer is a pooled Sprite2D that shares one soft glow texture, on an additive
## material. Each frame the native samples place the sprites, so no draw_* call is used. The
## gale body is still the shader field. The native library samples every layer from the
## authored clip, so replaying or scrubbing the attack gives the same frame.
##
## Coordinate spaces match aether_celestial_gale.h: gale space has its origin at the torso
## socket, +x toward the target. Floor space is at the Aether's feet. Contact space is at
## the target.

const GaleShader: Shader = preload("res://Assets/VFX/Shaders/AetherCelestialGale.gdshader")
const NATIVE_CLASS := "NemsisAetherCelestialGale"
const REQUIRED_METHODS := [
	"sample_charge", "sample_motes", "sample_ribbons", "sample_stars", "sample_flares",
	"sample_launch", "sample_floor", "sample_arcs", "sample_burst", "sample_lights",
]
const CHARGE_ARCS := 3
const CHARGE_POINTS := 24
const MOTE_COUNT := 12
const RIBBON_COUNT := 3
const RIBBON_POINTS := 25
const STAR_COUNT := 14
const FLARE_COUNT := 18
const LAUNCH_COUNT := 12
const FLOOR_RINGS := 3
const FLOOR_POINTS := 33
const ARC_COUNT := 3
const ARC_POINTS := 32
const BURST_COUNT := 20
const LIGHT_COUNT := 3
const MAX_DISTANCE := 4900.0
const MIN_DISTANCE := 1.0
# Field padding in units, so the glow reaches a little past both ends of the gale.
const PAD := 14.0
const FIELD_HEIGHT := 72.0
const GLOW_SIZE := 64
const GALE := Color(0.72, 0.94, 1.0)
const CORE := Color(0.96, 1.0, 1.0)
const AZURE := Color(0.45, 0.78, 1.0)
const FLOOR_TINT := Color(0.74, 0.92, 1.0)
const STAR_SATURATION := 0.35
const MOTE_SATURATION := 0.5
# Ribbon segments are stretched glows. Width is a fraction of the local half-width.
const RIBBON_WIDTH_FACTOR := 0.8
const STAR_WIDTH_FACTOR := 0.2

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
var _seconds := 0.0
var _glow: Texture2D
var _additive: CanvasItemMaterial
var _gale_root: Node2D
var _field: ColorRect
var _floor: Node2D
var _contact: Node2D
var _flare_pool: Array[Sprite2D] = []
var _ribbon_pool: Array[Sprite2D] = []
var _ribbon_crest_pool: Array[Sprite2D] = []
var _star_pool: Array[Sprite2D] = []
var _launch_pool: Array[Sprite2D] = []
var _mote_pool: Array[Sprite2D] = []
var _charge_pool: Array[Sprite2D] = []
var _floor_pool: Array[Sprite2D] = []
var _arc_pool: Array[Sprite2D] = []
var _burst_pool: Array[Sprite2D] = []
var _charge := PackedFloat32Array()
var _motes := PackedFloat32Array()
var _ribbons := PackedFloat32Array()
var _stars := PackedFloat32Array()
var _flares := PackedFloat32Array()
var _launch := PackedFloat32Array()
var _floor_rings := PackedFloat32Array()
var _arcs := PackedFloat32Array()
var _burst := PackedFloat32Array()
var _lights := PackedFloat32Array()
var _intensity := 0.0


func initialize() -> bool:
	if not ClassDB.class_exists(NATIVE_CLASS) or not ClassDB.can_instantiate(NATIVE_CLASS):
		push_error("Aether Celestial Gale requires the updated native library. Rebuild and restart Godot.")
		return false
	for method: String in REQUIRED_METHODS:
		if not ClassDB.class_has_method(NATIVE_CLASS, method):
			push_error("Aether Celestial Gale native library is missing %s. Rebuild and restart Godot." % method)
			return false
	_native = ClassDB.instantiate(NATIVE_CLASS) as RefCounted
	if not is_instance_valid(_native):
		return false
	_mobile = OS.has_feature("mobile")
	_glow = _make_glow_texture()
	_additive = CanvasItemMaterial.new()
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_gale_root = Node2D.new()
	_gale_root.name = "AetherGale"
	add_child(_gale_root)
	_field = ColorRect.new()
	_field.name = "AetherGaleField"
	_field.color = Color(0.0, 0.0, 0.0, 0.0)
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var field_material := ShaderMaterial.new()
	field_material.shader = GaleShader
	_field.material = field_material
	_gale_root.add_child(_field)
	# Draw order in gale space, back to front: flares, ribbons, stars, launch, motes, coil.
	_flare_pool = _pool(_gale_root, FLARE_COUNT)
	_ribbon_pool = _pool(_gale_root, RIBBON_COUNT * (RIBBON_POINTS - 1))
	_ribbon_crest_pool = _pool(_gale_root, RIBBON_COUNT * RIBBON_POINTS)
	_star_pool = _pool(_gale_root, 2 * STAR_COUNT)
	_launch_pool = _pool(_gale_root, LAUNCH_COUNT)
	_mote_pool = _pool(_gale_root, MOTE_COUNT)
	_charge_pool = _pool(_gale_root, CHARGE_ARCS * CHARGE_POINTS)
	_floor = Node2D.new()
	_floor.name = "AetherFloor"
	add_child(_floor)
	_floor_pool = _pool(_floor, FLOOR_RINGS * FLOOR_POINTS)
	_contact = Node2D.new()
	_contact.name = "AetherContact"
	add_child(_contact)
	_arc_pool = _pool(_contact, ARC_COUNT * ARC_POINTS)
	_burst_pool = _pool(_contact, BURST_COUNT)
	return true


## Sample every layer at the given clip time. The socket is the torso, the feet are the
## Aether's feet, and the target is the contact point. All are in the VFX canvas, as the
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
	_seconds = seconds
	_angle = delta.angle() if delta.length() > 0.001 else 0.0
	_distance = clampf(delta.length() / _unit, MIN_DISTANCE, MAX_DISTANCE)
	var frame := seconds * float(timing["fps"])
	_pre_contact = seconds < float(timing["impact"]) / float(timing["fps"])
	if not _sample_layers(frame, timing):
		hide()
		return
	show()
	_update_gale(seconds, timing, frame)
	_apply_layers()


## Warm-white lights for battle lighting: the torso charge, the gale head while it flies,
## and the contact flash. Gale-space lights are rotated to the target here.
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
	_motes = _native.call("sample_motes", frame, fps, release, impact, end, d)
	_ribbons = _native.call("sample_ribbons", frame, fps, release, impact, end, d)
	_stars = _native.call("sample_stars", frame, fps, release, impact, end, d)
	_flares = _native.call("sample_flares", frame, fps, release, impact, end, d)
	_launch = _native.call("sample_launch", frame, fps, release, impact, end, d)
	_floor_rings = _native.call("sample_floor", frame, fps, release, impact, end, d)
	_arcs = _native.call("sample_arcs", frame, fps, release, impact, end, d)
	_burst = _native.call("sample_burst", frame, fps, release, impact, end, d)
	_lights = _native.call("sample_lights", frame, fps, release, impact, end, d)
	return _charge.size() == CHARGE_ARCS * CHARGE_POINTS * 4 \
		and _motes.size() == MOTE_COUNT * 5 \
		and _ribbons.size() == RIBBON_COUNT * RIBBON_POINTS * 4 \
		and _stars.size() == STAR_COUNT * 5 \
		and _flares.size() == FLARE_COUNT * 5 \
		and _launch.size() == LAUNCH_COUNT * 5 \
		and _floor_rings.size() == FLOOR_RINGS * FLOOR_POINTS * 4 \
		and _arcs.size() == ARC_COUNT * ARC_POINTS * 4 \
		and _burst.size() == BURST_COUNT * 5 \
		and _lights.size() == LIGHT_COUNT * 5


func _update_gale(seconds: float, timing: Dictionary, frame: float) -> void:
	_gale_root.position = _home
	_gale_root.rotation = _angle
	_floor.position = _feet
	_contact.position = _target
	var span_frames := maxf(float(timing["impact"]) - float(timing["release"]), 0.001)
	var progress := clampf((frame - float(timing["release"])) / span_frames, 0.0, 1.0)
	var dissolve := clampf((frame - float(timing["impact"])) / maxf(float(timing["end"]) - float(timing["impact"]), 0.001), 0.0, 1.0)
	# The band ramps in with the gale and dissolves by the clip end.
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


## Sprite placement for every layer. Mobile skips every other flare, as the old canvas did.
func _apply_layers() -> void:
	var flare_step := 2 if _mobile else 1
	for i in range(FLARE_COUNT):
		var flare: Sprite2D = _flare_pool[i]
		if i % flare_step != 0:
			flare.visible = false
			continue
		_mote(flare, _flares, i * 5, GALE, 0.5, 0.7)
	for r in range(RIBBON_COUNT):
		_apply_ribbon(r)
		# A thin bright crest rides the centre of each band.
		_strand(_ribbon_crest_pool, r * RIBBON_POINTS, _ribbons, r * RIBBON_POINTS * 4, RIBBON_POINTS, CORE, 0.25, 0.9)
	for i in range(STAR_COUNT):
		_apply_star(i)
	for i in range(LAUNCH_COUNT):
		_shard(_launch_pool[i], _launch, i * 5, CORE, 1.4)
	for i in range(MOTE_COUNT):
		_mote(_mote_pool[i], _motes, i * 5, CORE, 0.7, MOTE_SATURATION)
	for a in range(CHARGE_ARCS):
		var tint := AZURE.lerp(CORE, float(a) / float(CHARGE_ARCS))
		_strand(_charge_pool, a * CHARGE_POINTS, _charge, a * CHARGE_POINTS * 4, CHARGE_POINTS, tint, 1.2, 1.0)
	# Floor halo under the Aether's feet, then the impact arcs and burst at the contact.
	for r in range(FLOOR_RINGS):
		_strand(_floor_pool, r * FLOOR_POINTS, _floor_rings, r * FLOOR_POINTS * 4, FLOOR_POINTS, FLOOR_TINT, 1.0, 1.0, true)
	for a in range(ARC_COUNT):
		_strand(_arc_pool, a * ARC_POINTS, _arcs, a * ARC_POINTS * 4, ARC_POINTS, CORE, 1.1, 1.0)
	for i in range(BURST_COUNT):
		_mote(_burst_pool[i], _burst, i * 5, CORE, 0.4, 0.5)


# One ribbon band: a stretched glow per segment between two centre points. The width
# comes from the half-width at each end, so the band tapers with the gale.
func _apply_ribbon(r: int) -> void:
	for i in range(RIBBON_POINTS - 1):
		var sprite: Sprite2D = _ribbon_pool[r * (RIBBON_POINTS - 1) + i]
		var k0 := (r * RIBBON_POINTS + i) * 4
		var k1 := k0 + 4
		if _ribbons.size() < k1 + 4:
			sprite.visible = false
			continue
		var a := Vector2(_ribbons[k0], _ribbons[k0 + 1]) * _unit
		var b := Vector2(_ribbons[k1], _ribbons[k1 + 1]) * _unit
		var half := (_ribbons[k0 + 2] + _ribbons[k1 + 2]) * 0.5 * _unit
		var alpha := (_ribbons[k0 + 3] + _ribbons[k1 + 3]) * 0.5
		_streak(sprite, a, b, maxf(half * RIBBON_WIDTH_FACTOR, 1.0), GALE, alpha)


# One four-point star as two crossed streaks. It spins with the clock, so the stars
# shimmer as they drift.
func _apply_star(i: int) -> void:
	var along_sprite: Sprite2D = _star_pool[i * 2]
	var across_sprite: Sprite2D = _star_pool[i * 2 + 1]
	var k := i * 5
	if _stars.size() < k + 5 or _stars[k + 2] <= 0.01:
		along_sprite.visible = false
		across_sprite.visible = false
		return
	var centre := Vector2(_stars[k], _stars[k + 1]) * _unit
	var reach := maxf(_stars[k + 3] * _unit, 0.8)
	var spin := _seconds * 3.0 + float(i)
	var along := Vector2.from_angle(spin) * reach
	var across := Vector2.from_angle(spin).orthogonal() * reach * 0.35
	var colour := Color.from_hsv(fposmod(_stars[k + 4], 1.0), STAR_SATURATION, 1.0)
	var alpha := clampf(_stars[k + 2], 0.0, 1.0)
	var width := maxf(reach * STAR_WIDTH_FACTOR, 0.4)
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


# Every gale layer is a light, so every pooled sprite is additive.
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
func _mote(sprite: Sprite2D, data: PackedFloat32Array, k: int, base: Color, hue_mix: float, saturation: float = 0.9) -> void:
	if data.size() < k + 5:
		sprite.visible = false
		return
	var alpha := data[k + 2]
	if alpha <= 0.01:
		sprite.visible = false
		return
	var radius := maxf(data[k + 3] * _unit, 0.6)
	var hued := Color.from_hsv(fposmod(data[k + 4], 1.0), saturation, 1.0)
	var colour := base.lerp(hued, hue_mix)
	_place(sprite, Vector2(data[k], data[k + 1]) * _unit, radius * 2.0, colour, alpha)
