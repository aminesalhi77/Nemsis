extends Node2D
class_name ArenaRefereeRig
## Independent noncombatant. Native Skeleton2D + weighted Polygon2D skin and
## manually clocked AnimationPlayer. No CharacterStats/TurnManager/MutantRig.
const RIG_PATH := "res://Assets/Characters/Referee/Referee_Rig.json"
const MOTION_PATH := "res://Assets/Characters/Referee/Referee_Motion.json"

var skeleton: Skeleton2D
var player: AnimationPlayer
var bones: Dictionary = {}
var layers: Dictionary = {}
var data: Dictionary = {}
var motion_data: Dictionary = {}
var origin := Vector2.ZERO
var visible_height: float = 1.0
var elapsed: float = 0.0
var speed: float = 1.0
var paused: bool = false
var bind_pose: bool = false
var _rest: Dictionary = {}
var _bind_inverse: Dictionary = {}
var _overlay: Node2D
var _current_clip: String = "watch_idle"
var _clip_length: float = 4.0

class BoneOverlay extends Node2D:
	var rig: Node2D
	func _draw() -> void:
		var points: Dictionary = rig.bone_points()
		for key in points:
			var bone: Bone2D = rig.bones[key]
			var parent := bone.get_parent() as Bone2D
			if parent:
				draw_line(points[str(parent.name)], points[key], Color("60e0d4"), 2.0, true)
			draw_circle(points[key], 4, Color("ffe1a0"))
		for contact in rig.data["authoring"]["boot_contacts"]:
			var point: Vector2 = rig.deck_point(Vector2(contact[0], contact[1]) - rig.origin)
			draw_circle(point, 6, Color("ff896c"), false, 2.0, true)

func _ready() -> void:
	build()

func build() -> bool:
	if skeleton: return true
	var rig_json: Variant = JSON.parse_string(FileAccess.get_file_as_string(RIG_PATH))
	var motion_json: Variant = JSON.parse_string(FileAccess.get_file_as_string(MOTION_PATH))
	if rig_json is not Dictionary or motion_json is not Dictionary:
		push_error("Referee rig: invalid authoring data")
		return false
	data = rig_json
	motion_data = motion_json
	origin = _vec(data["origin"])
	visible_height = float(data["visible_bounds"][3]) - float(data["visible_bounds"][1])
	skeleton = Skeleton2D.new()
	skeleton.name = "Skeleton2D"
	add_child(skeleton)
	var root_bone := Bone2D.new()
	root_bone.name = "root"
	root_bone.set_autocalculate_length_and_angle(false)
	root_bone.length = 40
	skeleton.add_child(root_bone)
	root_bone.rest = root_bone.transform
	bones["root"] = root_bone
	_rest["root"] = Vector2.ZERO
	_bind_inverse["root"] = Transform2D.IDENTITY
	var pending: Array = data["bones"].keys()
	while not pending.is_empty():
		var progress: bool = false
		for key in pending.duplicate():
			var spec: Dictionary = data["bones"][key]
			var parent: String = str(spec["parent"])
			if not bones.has(parent): continue
			var bone := Bone2D.new()
			bone.name = str(key)
			bone.set_autocalculate_length_and_angle(false)
			bone.length = 40
			var joint: Vector2 = _vec(spec["joint"]) - origin
			var parent_joint: Vector2 = Vector2.ZERO if parent == "root" else _vec(data["bones"][parent]["joint"]) - origin
			bone.position = joint - parent_joint
			(bones[parent] as Bone2D).add_child(bone)
			bone.rest = bone.transform
			bones[key] = bone
			_rest[key] = bone.position
			_bind_inverse[key] = Transform2D(0.0, -joint)
			pending.erase(key)
			progress = true
		if not progress:
			push_error("Referee rig: cyclic or missing bone parent")
			return false
	for key in ["deck", "rider", "thruster"]:
		var spec: Dictionary = data["layers"][key]
		var skin := Polygon2D.new()
		skin.name = key.capitalize() + "Skin"
		skin.texture = load(RIG_PATH.get_base_dir().path_join(spec["texture"])) as Texture2D
		skin.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var vertices := PackedVector2Array()
		var uvs := PackedVector2Array()
		for point in spec["vertices"]:
			vertices.append(_vec(point) - origin)
			uvs.append(_vec(point))
		skin.polygon = vertices
		skin.uv = uvs
		var triangles: Array[PackedInt32Array] = []
		for triangle in spec["triangles"]: triangles.append(PackedInt32Array(triangle))
		skin.polygons = triangles
		add_child(skin)
		skin.skeleton = skin.get_path_to(skeleton)
		for bone_name in spec["weights"]:
			var weights := PackedFloat32Array(spec["weights"][bone_name])
			if weights.count(0.0) == weights.size(): continue
			skin.add_bone(skeleton.get_path_to(bones[bone_name]), weights)
		layers[key] = skin
	player = AnimationPlayer.new()
	player.name = "AnimationPlayer"
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	add_child(player)
	var library := AnimationLibrary.new()
	library.add_animation("bind", _animation({"fps":24, "frames":1, "loop":true, "poses":[{"frame":0,"bones":{}}]}))
	for clip_name in motion_data["animations"]:
		if clip_name == "bind": continue
		library.add_animation(clip_name, _animation(motion_data["animations"][clip_name]))
	player.add_animation_library("", library)
	_overlay = BoneOverlay.new()
	_overlay.name = "BoneOverlay"
	_overlay.set("rig", self)
	_overlay.hide()
	add_child(_overlay)
	play_idle()
	return true

func _animation(spec: Dictionary) -> Animation:
	var result := Animation.new()
	var fps: float = float(spec["fps"])
	result.length = float(spec["frames"]) / fps
	result.loop_mode = Animation.LOOP_LINEAR if spec["loop"] else Animation.LOOP_NONE
	for key in bones:
		var bone: Bone2D = bones[key]
		for property_name in ["position", "rotation"]:
			var track: int = result.add_track(Animation.TYPE_VALUE)
			result.track_set_path(track, NodePath(str(get_path_to(bone)) + ":" + property_name))
			# Linear curves keep the foot-safe authored envelope (no cubic overshoot).
			result.track_set_interpolation_type(track, Animation.INTERPOLATION_LINEAR)
			for pose in spec["poses"]:
				var transform: Dictionary = pose["bones"].get(key, {})
				var value: Variant = (_rest[key] as Vector2) + _vec(transform.get("move", [0,0])) if property_name == "position" else deg_to_rad(float(transform.get("angle", 0)))
				result.track_insert_key(track, float(pose["frame"]) / fps, value)
	return result

func _process(delta: float) -> void:
	advance_pose(delta)

func advance_pose(delta: float) -> void:
	if not player or paused: return
	var step: float = maxf(0.0, delta) * speed
	elapsed = fposmod(elapsed + step, _clip_length)
	player.advance(step)
	_refresh_secondary()

func set_clip(name: String) -> void:
	if not player: return
	if not motion_data.has("animations") or name not in motion_data["animations"]:
		name = "watch_idle"
	_current_clip = name
	var spec: Dictionary = motion_data["animations"][name]
	_clip_length = float(spec.get("frames", 96)) / float(spec.get("fps", 24))
	bind_pose = false
	elapsed = 0.0
	player.stop()
	player.play(name)
	player.advance(0)
	_refresh_secondary()
	var face: Sprite2D = get_node_or_null("FaceOverlay") as Sprite2D
	if face:
		match name:
			"Shocked": face.texture = load("res://Assets/Characters/Referee/Referee_Face_Shocked.png")
			"Take_Cover": face.texture = load("res://Assets/Characters/Referee/Referee_Face_Scared.png")
			"Celebrate", "Enjoying": face.texture = load("res://Assets/Characters/Referee/Referee_Face_Happy.png")
			_: pass

func play_idle() -> void:
	set_clip("watch_idle")

func show_bind_pose(enabled: bool) -> void:
	bind_pose = enabled
	elapsed = 0
	player.stop()
	if enabled:
		_current_clip = "bind"
		_clip_length = 1.0 / 24.0
		player.play("bind")
	else:
		set_clip("watch_idle")
	player.advance(0)
	_refresh_secondary()

func seek(seconds: float) -> void:
	if not player: return
	elapsed = clampf(seconds, 0, _clip_length)
	player.seek(0.0 if bind_pose else elapsed, true)
	_refresh_secondary()

func _refresh_secondary() -> void:
	var thruster: Polygon2D = layers.get("thruster") as Polygon2D
	if thruster:
		var pulse: float = 1.0 if bind_pose else 0.88 + 0.12 * cos(elapsed * TAU / 2.0)
		thruster.modulate = Color(1, 1, 1, pulse)
	if _overlay and _overlay.visible: _overlay.queue_redraw()

func set_debug_bones(enabled: bool) -> void:
	if _overlay:
		_overlay.visible = enabled
		_overlay.queue_redraw()

func bone_points() -> Dictionary:
	var points: Dictionary = {}
	for key in bones:
		points[key] = global_transform.affine_inverse() * (bones[key] as Bone2D).global_position
	return points

func deck_point(bind_point: Vector2) -> Vector2:
	return global_transform.affine_inverse() * (bones["deck"] as Bone2D).global_transform * (_bind_inverse["deck"] as Transform2D) * bind_point

## CPU skin probe for tests, not an alternative renderer or visual proof.
func skin_vertex(layer_name: String, index: int) -> Vector2:
	var skin: Polygon2D = layers[layer_name]
	var point: Vector2 = skin.polygon[index]
	var output := Vector2.ZERO
	var sum: float = 0
	for i in range(skin.get_bone_count()):
		var weight: float = skin.get_bone_weights(i)[index]
		if weight <= 0: continue
		var bone: Bone2D = skeleton.get_node(skin.get_bone_path(i)) as Bone2D
		var transform: Transform2D = global_transform.affine_inverse() * bone.global_transform * (_bind_inverse[str(bone.name)] as Transform2D)
		output += transform * point * weight
		sum += weight
	return output / sum if sum > 0 else point

static func _vec(value: Array) -> Vector2:
	return Vector2(float(value[0]), float(value[1]))
