class_name DjinnRig
extends Node2D
## Procedural djinn rig. It builds a Skeleton2D with a weighted-mesh body and
## rigid smoke, wind and head parts from djinn_rig.json, then animates it.
##
## The seven techniques, each in one place below:
##   1. Weighted mesh deformation   -> skinned Polygon2D parts (torso, arms, legs)
##   2. Secondary motion (springs)  -> tails, smoke, wind, hand and head lag behind the body
##   3. Idle life                   -> breathing, hip bob, noise on every joint, blinks,
##                                     wandering gaze, wind orbit, drifting motes
##   4. Animation principles        -> cast anticipation, strike squash, follow-through,
##                                     hand and tail flicks
##   5. Expression parameters       -> params dictionary drives every layer
##   6. 2.5D depth layers           -> back, body and front layers shift with the gaze
##   7. Shader motion               -> Assets/VFX/Shaders/Djinn.gdshader on smoke, wind, head

const RIG_PATH := "res://Assets/Mutants/Djinn/Rig/djinn_rig.json"
const PARTS_PATH := "res://Assets/Mutants/Djinn/Parts/%s.png"
const WAVE_SHADER: Shader = preload("res://Assets/VFX/Shaders/Djinn.gdshader")

const BACK_LAYER := ["tail_l", "tail_r", "smoke"]
const FRONT_LAYER := ["hand_l", "hand_r", "wind", "sash", "head"]
const SHADED_PARTS := ["tail_l", "tail_r", "smoke", "wind", "head"]
const SPRING_STIFFNESS := {"tail_l": 60.0, "tail_r": 60.0, "smoke": 40.0, "wind": 90.0, "head": 80.0, "hand_l": 70.0}
const SPRING_DAMPING := 9.0
const IDLE_BONES := ["spine", "neck", "shoulder_l", "shoulder_r", "elbow_l", "elbow_r", "wrist_l", "wrist_r", "hip_l", "hip_r", "knee_l", "knee_r", "ankle_l", "ankle_r"]
const CAST_STRIKE := 0.18
const CAST_FOLLOW := 0.36
const CAST_END := 1.4
const BLINK_TIME := 0.2
const GLOW_SIZE := 32

# 5. Expression parameters. Animations and gameplay only change these values.
var params := {
	"breath": 0.6,      # 0..1 how much the chest and hip rise
	"head_yaw": 0.0,    # -1..1 turn the head toward a side; 0 lets it wander
	"wind": 0.6,        # 0..1 how strongly the smoke, wind and motes move
	"glow": 1.0,        # 0..2 gem and smoke brightness
	"mood": 0.0,        # -1..1 calm to agitated, speeds shimmer and wind
}

var skeleton: Skeleton2D
var bones := {}           # bone name -> Bone2D
var pivots := {}          # part name -> Node2D (rotates a rigid part about its joint)
var sprites := {}         # part name -> Sprite2D
var _joint := {}          # bone name -> absolute joint position in the source image
var _rest_local := {}     # bone name -> rest position relative to its parent
var _spring := {}         # part name -> Vector2(angle, angular velocity)
var _depth := {}          # part name -> parallax depth 0..1
var _time := 0.0
var _cast_t := -1.0
var _cast_struck := false
var _squash := 0.0
var _hip_prev := Vector2.ZERO
var _hip_vel := Vector2.ZERO
var _gaze := 0.0
var _blink_t := -1.0
var _blink_timer := 2.0
var _flick_timer := 6.0
var _tail_timer := 7.0
var _motes: CPUParticles2D
var _rig: Dictionary = {}


func _ready() -> void:
	_rig = _load_rig()
	if _rig.is_empty():
		push_error("Djinn rig data is missing or invalid: " + RIG_PATH)
		return
	_build()
	_build_motes()


func set_param(key: String, value: float) -> void:
	if params.has(key):
		params[key] = clampf(value, -1.0 if key in ["head_yaw", "mood"] else 0.0, 2.0 if key == "glow" else 1.0)


# 4. Animation principles: anticipation, strike and follow-through.
func trigger_cast() -> void:
	_cast_t = 0.0
	_cast_struck = false


func _load_rig() -> Dictionary:
	var file := FileAccess.open(RIG_PATH, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		return parsed
	return {}


func _vec(value: Variant) -> Vector2:
	var a: Array = value
	return Vector2(float(a[0]), float(a[1]))


func _build() -> void:
	skeleton = Skeleton2D.new()
	skeleton.name = "Skeleton"
	add_child(skeleton)

	# Bones, parents first. A bone's rest transform is its build-time transform.
	for entry_value in _rig["bones"]:
		var entry: Dictionary = entry_value
		var bone_name: String = entry["name"]
		var bone := Bone2D.new()
		bone.name = bone_name
		var parent_name: Variant = entry["parent"]
		var absolute := _vec(entry["position"])
		var parent_node: Node = skeleton
		var parent_joint := Vector2.ZERO
		if parent_name != null:
			parent_node = bones[parent_name]
			parent_joint = _joint[parent_name]
		parent_node.add_child(bone)
		bone.position = absolute - parent_joint
		bone.set_rest(bone.transform)
		bones[bone_name] = bone
		_joint[bone_name] = absolute
		_rest_local[bone_name] = bone.position

	# Rigid parts: a pivot at the joint, with the sprite offset from it.
	for part_value in _rig["rigid_parts"]:
		var part: Dictionary = part_value
		var part_name: String = part["name"]
		var joint: Vector2 = _joint[part["bone"]]
		var pivot := Node2D.new()
		pivot.name = part_name + "_pivot"
		bones[part["bone"]].add_child(pivot)
		var sprite := Sprite2D.new()
		sprite.name = part_name
		sprite.centered = false
		sprite.texture = load(PARTS_PATH % part_name)
		var bbox: Array = part["bbox"]
		sprite.position = Vector2(float(bbox[0]), float(bbox[1])) - joint
		sprite.z_index = _layer_z(part_name)
		if part_name in SHADED_PARTS:
			sprite.material = _wave_material()
		pivot.add_child(sprite)
		pivots[part_name] = pivot
		sprites[part_name] = sprite
		_depth[part_name] = _layer_depth(part_name)

	# Skinned parts: a Polygon2D whose vertices take weights from the bones.
	for mesh_value in _rig["skinned_parts"]:
		var mesh: Dictionary = mesh_value
		var part_name: String = mesh["name"]
		var poly := Polygon2D.new()
		poly.name = part_name
		skeleton.add_child(poly)
		poly.texture = load(PARTS_PATH % part_name)
		var vertices := PackedVector2Array()
		for vertex in mesh["vertices"]:
			vertices.append(_vec(vertex))
		var uvs := PackedVector2Array()
		for uv in mesh["uvs"]:
			uvs.append(_vec(uv))
		poly.polygon = vertices
		poly.uv = uvs
		var triangles: Array[PackedInt32Array] = []
		for triangle in mesh["triangles"]:
			triangles.append(PackedInt32Array(triangle))
		poly.polygons = triangles
		poly.skeleton = poly.get_path_to(skeleton)
		for bone_name in mesh["bones"]:
			var weights := PackedFloat32Array(mesh["weights"][bone_name])
			poly.add_bone(poly.get_path_to(bones[bone_name]), weights)
		_depth[part_name] = _layer_depth(part_name)

	_hip_prev = bones["hip"].position


func _layer_z(part_name: String) -> int:
	if part_name in BACK_LAYER:
		return -1
	if part_name in FRONT_LAYER:
		return 2
	return 0


# 6. Depth: back layers move most with the gaze, front layers least.
func _layer_depth(part_name: String) -> float:
	if part_name in BACK_LAYER:
		return 0.6
	if part_name in FRONT_LAYER:
		return 0.15
	return 0.3


func _wave_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = WAVE_SHADER
	return mat


func _glow_texture() -> Texture2D:
	var image := Image.create(GLOW_SIZE, GLOW_SIZE, false, Image.FORMAT_RGBA8)
	var half := float(GLOW_SIZE) * 0.5
	for y in range(GLOW_SIZE):
		for x in range(GLOW_SIZE):
			var d := Vector2(float(x) + 0.5 - half, float(y) + 0.5 - half).length() / half
			var a := clampf(1.0 - d, 0.0, 1.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, a * a))
	return ImageTexture.create_from_image(image)


# 3. Idle life: motes that drift up around the body, in additive light.
func _build_motes() -> void:
	_motes = CPUParticles2D.new()
	_motes.name = "Motes"
	_motes.position = Vector2(240.0, 330.0)
	_motes.z_index = 3
	_motes.amount = 24
	_motes.lifetime = 3.2
	_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_motes.emission_rect_extents = Vector2(150.0, 300.0)
	_motes.direction = Vector2(0.0, -1.0)
	_motes.spread = 25.0
	_motes.gravity = Vector2(0.0, -6.0)
	_motes.initial_velocity_min = 4.0
	_motes.initial_velocity_max = 14.0
	_motes.scale_amount_min = 0.25
	_motes.scale_amount_max = 0.6
	_motes.color = Color(0.7, 0.9, 1.0, 0.7)
	_motes.texture = _glow_texture()
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_motes.material = mat
	add_child(_motes)


func _process(delta: float) -> void:
	if skeleton == null or _rig.is_empty():
		return
	_time += delta
	_update_life(delta)
	_update_idle()
	_update_cast(delta)
	_update_springs(delta)
	_update_parallax()
	_update_shader()


# 3. Blink, gaze wander and the timed flicks that keep the figure from freezing.
func _update_life(delta: float) -> void:
	_blink_timer -= delta
	if _blink_timer <= 0.0 and _blink_t < 0.0:
		_blink_t = 0.0
		_blink_timer = randf_range(2.5, 5.0)
	if _blink_t >= 0.0:
		_blink_t += delta
		if _blink_t >= BLINK_TIME:
			_blink_t = -1.0
	var closing := 0.0
	if _blink_t >= 0.0:
		closing = sin(PI * clampf(_blink_t / BLINK_TIME, 0.0, 1.0))
	var head_mat := sprites["head"].material as ShaderMaterial
	head_mat.set_shader_parameter("blink", closing)

	var yaw: float = params["head_yaw"]
	var wander := 0.5 * sin(_time * 0.37) + 0.25 * sin(_time * 0.91)
	_gaze = clampf(yaw + wander * (1.0 - absf(yaw)), -1.0, 1.0)

	_flick_timer -= delta
	if _flick_timer <= 0.0:
		_flick_timer = randf_range(5.0, 9.0)
		_add_impulse("hand_l", 2.5)
	_tail_timer -= delta
	if _tail_timer <= 0.0:
		_tail_timer = randf_range(6.0, 10.0)
		_add_impulse("tail_r", 3.0)


# 3. Idle life: breathing, hip bob and per-joint noise that never repeats in step.
func _update_idle() -> void:
	var breath: float = params["breath"]
	var bob := sin(_time * 1.6) * 2.5 * breath
	bones["hip"].position = _rest_local["hip"] + Vector2(0.0, bob)
	var spine: Node2D = bones["spine"]
	spine.scale = Vector2(1.0, 1.0 + 0.015 * breath * sin(_time * 1.6) - _squash)
	for i in range(IDLE_BONES.size()):
		var bone_name: String = IDLE_BONES[i]
		var phase := float(i) * 1.37
		var noise := sin(_time * 0.9 + phase) + 0.5 * sin(_time * 2.1 + phase * 1.7)
		bones[bone_name].rotation = 0.025 * breath * noise + _cast_rotation(bone_name)


# Cast rotation for the arm that is casting (right arm, wrist and elbow).
func _cast_rotation(bone_name: String) -> float:
	if _cast_t < 0.0:
		return 0.0
	var strength := 1.0 if bone_name in ["wrist_r", "elbow_r"] else 0.0
	return _cast_pose(_cast_t) * strength * (0.6 if bone_name == "elbow_r" else 1.0)


func _cast_pose(t: float) -> float:
	if t < CAST_STRIKE:
		return -0.35 * _smooth(t / CAST_STRIKE)
	if t < CAST_FOLLOW:
		return lerpf(-0.35, 0.55, _smooth((t - CAST_STRIKE) / (CAST_FOLLOW - CAST_STRIKE)))
	var settle := t - CAST_FOLLOW
	return 0.55 * exp(-6.0 * settle) * cos(14.0 * settle)


func _smooth(x: float) -> float:
	var c := clampf(x, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)


func _update_cast(delta: float) -> void:
	if _cast_t < 0.0:
		return
	_cast_t += delta
	_squash = maxf(0.0, _squash - delta * 0.3)
	if not _cast_struck and _cast_t >= CAST_FOLLOW:
		_cast_struck = true
		# Animation principle: the strike gives the wind a kick and squashes the torso.
		_add_impulse("wind", 5.0)
		_squash = 0.06
	if _cast_t > CAST_END:
		_cast_t = -1.0


# 2. Secondary motion: each rigid part is a damped spring that lags the body.
func _update_springs(delta: float) -> void:
	var dt := minf(delta, 1.0 / 30.0)
	var hip_now: Vector2 = bones["hip"].position
	if dt > 0.0:
		_hip_vel = (hip_now - _hip_prev) / dt
	_hip_prev = hip_now
	var wind: float = params["wind"]
	var mood: float = params["mood"]
	var shiver := 1.0 + 0.5 * mood
	var targets := {
		"tail_l": -_hip_vel.x * 0.0015 + wind * 0.12 * sin(_time * 1.7 * shiver),
		"tail_r": -_hip_vel.x * 0.0015 + wind * 0.12 * sin(_time * 1.7 * shiver + 1.3),
		"smoke": wind * 0.05 * sin(_time * 1.1 * shiver),
		"wind": wind * 0.25 * sin(_time * 2.2 * shiver),
		"head": _gaze * 0.12,
		"hand_l": 0.0,
	}
	for part_name in targets:
		var angle := _step_spring(part_name, targets[part_name], dt)
		pivots[part_name].rotation = angle


func _step_spring(part_name: String, target: float, dt: float) -> float:
	var state: Vector2 = _spring.get(part_name, Vector2.ZERO)
	var stiffness: float = SPRING_STIFFNESS[part_name]
	var accel := -stiffness * (state.x - target) - SPRING_DAMPING * state.y
	state.y += accel * dt
	state.x += state.y * dt
	_spring[part_name] = state
	return state.x


func _add_impulse(part_name: String, velocity: float) -> void:
	var state: Vector2 = _spring.get(part_name, Vector2.ZERO)
	state.y += velocity
	_spring[part_name] = state


# 6. Parallax follows the gaze, and the wind swirl orbits the casting hand.
func _update_parallax() -> void:
	var wind: float = params["wind"]
	for part_name in pivots:
		var depth: float = _depth.get(part_name, 0.3)
		var pivot: Node2D = pivots[part_name]
		var offset := Vector2(_gaze * 8.0 * depth, 0.0)
		if part_name == "wind":
			offset += Vector2(cos(_time * 1.3), sin(_time * 1.3) * 0.6) * 5.0 * wind
		pivot.position = offset


# 7. Shader motion: pulse the gem, shimmer the smoke, and close the eyelids.
func _update_shader() -> void:
	var glow: float = params["glow"]
	var wind: float = params["wind"]
	var mood: float = params["mood"]
	for part_name in SHADED_PARTS:
		var sprite: Sprite2D = sprites[part_name]
		var mat := sprite.material as ShaderMaterial
		if mat == null:
			continue
		mat.set_shader_parameter("glow", glow * (1.0 + 0.2 * mood))
		mat.set_shader_parameter("shimmer", 0.003 + 0.01 * wind)
