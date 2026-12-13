extends Sprite2D
class_name CombatSpriteAnimator
## Combat-facing compatibility name. Presentation is now skeleton-only; the
## Sprite2D itself has no texture. All motion belongs to the reusable MutantRig.

signal animation_finished(state_name: String)
signal impact_reached(state_name: String)

const STATE_IDLE: String = "idle"
const STATE_ATTACK: String = "attack"
const STATE_HURT: String = "hurt"
const STATE_DIE: String = "die"
const STATE_FLEX: String = "flex"
const ALL_STATES: Array[String] = ["idle", "attack", "hurt", "die", "flex"]
const RigScript = preload("res://Scripts/Mutants/MutantRig.gd")

@export var animation_speed: float = 10.0
# Battle may slow only attacks; idle, flex and hurt retain their normal rate.
var attack_speed_multiplier: float = 1.0
var sheet_prefix: String = "Cheester" # Legacy identity API; not a sheet lookup.
var current_state: String = STATE_IDLE
var current_frame_in_anim: int = 0
var idle_sheet: Texture2D # Full master for static portraits, NEVER a 4x2 sheet.
var rig: MutantRig
var _attack_motion: String = "attack"
var _rig_path: String = ""
var _motion_path: String = ""
var _defeat_locked: bool = false
var _finished_emitted: bool = false
var _impact_emitted: bool = false
var _expression_sprite: Sprite2D
var _expression_original: Texture2D
var _expression_path: String = ""

func _ready() -> void:
	if rig == null:
		configure_rig()

func configure_rig(rig_path: String = MutantRig.DEFAULT_RIG, motion_path: String = MutantRig.DEFAULT_MOTION) -> void:
	_clear_attack_expression()
	texture = null
	hframes = 1
	vframes = 1
	material = null
	if rig != null and (_rig_path != rig_path or _motion_path != motion_path):
		remove_child(rig)
		rig.free()
		rig = null
	if rig == null:
		rig = RigScript.new()
		rig.name = "MutantRig"
		add_child(rig)
		if not rig.build(rig_path, motion_path):
			push_error("Could not build mutant skeleton")
			return
		rig.impact_reached.connect(_on_impact)
		rig.motion_finished.connect(_on_motion_finished)
	_rig_path = rig_path
	_motion_path = motion_path
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(rig_path))
	sheet_prefix = str(data.get("name", "Unrigged"))
	rig.scale.x = -1.0 if flip_h != rig.native_faces_left else 1.0
	idle_sheet = load(rig_path.get_base_dir().path_join(str(data["master"]))) as Texture2D
	force_revive_for_new_match()

func set_animation_speed(speed: float) -> void:
	animation_speed = maxf(0.5, speed)

func get_impact_time() -> float:
	return rig.impact_time() / attack_playback_speed() if rig else 8.0 / 24.0 / attack_playback_speed()

func frames_in_state(state_name: String) -> int:
	if rig == null:
		return 1
	var spec: Dictionary = rig.motions.get(_motion_name(state_name), {})
	return int(spec.get("frames", 1))

func is_playing(state_name: String) -> bool:
	return current_state == _normalize_state(state_name)

func get_visual_height() -> float:
	return (rig.master_size.y if rig else 1536.0) * absf(scale.y)

func get_world_visual_height() -> float:
	return (rig.master_size.y if rig else 1536.0) * absf(global_scale.y)

func get_visual_width(_state_name: String = "") -> float:
	return (rig.master_size.x if rig else 2624.0) * 1.12 * absf(scale.x)

func suggest_display_scale(target_height: float, max_width: float = 0.0) -> float:
	var dimensions: Vector2 = rig.master_size if rig else Vector2(2624, 1536)
	var fit: float = target_height / dimensions.y
	if max_width > 0:
		fit = minf(fit, max_width / (dimensions.x * 1.12))
	return clampf(fit, 0.001, 3.0)

func play_animation(state_name: String) -> void:
	if state_name.begins_with("attack_"):
		play_attack_presentation(state_name)
		return
	var next: String = _normalize_state(state_name)
	if rig == null or _defeat_locked:
		return
	if current_state == next:
		return
	if next != STATE_ATTACK:
		_clear_attack_expression()
	current_state = next
	_finished_emitted = false
	_impact_emitted = false
	if next == STATE_DIE:
		_defeat_locked = true
	# No pending timer/tween can restore a flex pose over a combat action.
	rig.play(_motion_name(next), true)

func play_attack_presentation(motion_key: String) -> bool:
	# Explicit authored study/move selection, never a random attack variant.
	# This API only changes presentation; combat move selection is a later step.
	if rig == null or _defeat_locked or not motion_key.begins_with("attack") or not rig.motions.has(motion_key):
		return false
	_attack_motion = motion_key
	current_state = STATE_IDLE
	play_animation(STATE_ATTACK)
	return true

func play_state_and_wait(state_name: String, max_wait: float = 4.0) -> void:
	play_animation(state_name)
	await wait_for_state_end(state_name, max_wait)

func wait_for_state_end(state_name: String, max_wait: float = 4.0) -> void:
	var normalized: String = _normalize_state(state_name)
	var started: int = Time.get_ticks_msec()
	while is_inside_tree() and current_state == normalized and not _finished_emitted:
		await get_tree().process_frame
		if Time.get_ticks_msec() - started >= int(max_wait * 1000):
			return

func wait_for_impact(max_wait: float = 3.0) -> void:
	var started: int = Time.get_ticks_msec()
	while is_inside_tree() and current_state == STATE_ATTACK and not _impact_emitted:
		await get_tree().process_frame
		if Time.get_ticks_msec() - started >= int(max_wait * 1000):
			return

func force_revive_for_new_match() -> void:
	_clear_attack_expression()
	_defeat_locked = false
	_attack_motion = "attack"
	_finished_emitted = false
	_impact_emitted = false
	current_state = STATE_IDLE
	current_frame_in_anim = 0
	if rig:
		rig.play("idle", true, 0.0)
		rig.randomize_idle_phase()

func has_state(state_name: String) -> bool:
	return rig != null and rig.motions.has(_motion_name(state_name))

func _process(delta: float) -> void:
	if rig == null:
		return
	rig.scale.x = -1.0 if flip_h != rig.native_faces_left else 1.0
	rig.modulate = self_modulate
	var previous: String = current_state
	rig.advance(delta * (attack_playback_speed() if current_state == STATE_ATTACK else _speed()))
	sample_attack_expression()
	current_state = _normalize_state(rig.state)
	if current_state != previous:
		_finished_emitted = false
		if current_state == STATE_ATTACK:
			_impact_emitted = false
	var spec: Dictionary = rig.motions.get(rig.state, {})
	var count: int = int(spec.get("frames", 1))
	var frame_float: float = rig.elapsed * float(spec.get("fps", 24))
	current_frame_in_anim = int(frame_float) % count if current_state == STATE_IDLE else mini(int(frame_float), count - 1)

func _on_impact() -> void:
	if current_state == STATE_ATTACK and not _impact_emitted:
		_impact_emitted = true
		impact_reached.emit(STATE_ATTACK)

func _on_motion_finished(motion_name: String) -> void:
	_finished_emitted = true
	animation_finished.emit(_normalize_state(motion_name))

func attack_playback_speed() -> float:
	return maxf(0.05, _speed() * attack_speed_multiplier)

func _speed() -> float:
	return maxf(0.05, animation_speed / 10.0)

func _motion_name(state_name: String) -> String:
	if state_name.begins_with("attack_"):
		return state_name
	var normalized: String = _normalize_state(state_name)
	if normalized == STATE_ATTACK:
		return _attack_motion
	return "defeat" if normalized == STATE_DIE else normalized

func _normalize_state(state_name: String) -> String:
	if state_name.begins_with("attack_"):
		return STATE_ATTACK
	match state_name:
		"die", "defeat", "death": return STATE_DIE
		"attack", "strike": return STATE_ATTACK
		"hurt", "hit": return STATE_HURT
		"flex", "taunt": return STATE_FLEX
		_: return STATE_IDLE

# Optional clip metadata: expression = {part, texture, start, end}; start/end
# are frame indices. Never assumes that a given mutant has an angry head.
func sample_attack_expression() -> void:
	if not is_instance_valid(rig) or not rig.state.begins_with("attack"):
		_clear_attack_expression()
		return
	var spec: Dictionary = rig.motions.get(rig.state, {})
	var expression: Variant = spec.get("expression", {})
	if not expression is Dictionary or expression.is_empty():
		_clear_attack_expression()
		return
	var frame: float = rig.elapsed * float(spec.get("fps", 24))
	var part := str(expression.get("part", ""))
	var path := str(expression.get("texture", ""))
	if frame < float(expression.get("start", 0)) or frame >= float(expression.get("end", 0)) or not rig.art.has(part) or not ResourceLoader.exists(path):
		_clear_attack_expression()
		return
	var sprite: Sprite2D = rig.art[part] as Sprite2D
	if not is_instance_valid(sprite):
		_clear_attack_expression()
		return
	if _expression_sprite != sprite or _expression_path != path:
		_clear_attack_expression()
		var alternate := load(path) as Texture2D
		if alternate == null:
			return
		_expression_sprite = sprite
		_expression_original = sprite.texture
		_expression_path = path
		sprite.texture = alternate

func _clear_attack_expression() -> void:
	if is_instance_valid(_expression_sprite):
		_expression_sprite.texture = _expression_original
	_expression_sprite = null
	_expression_original = null
	_expression_path = ""
