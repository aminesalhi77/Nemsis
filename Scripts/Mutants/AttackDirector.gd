extends Node2D
class_name AttackDirector
## One clock owns the posed body, delivery, trails and contact signal. It is
## shared by the battle adapter and studio; no anchored Control is animated.
signal contact_reached
signal completed
signal environment_light_sampled(color: Color, world_position: Vector2, strength: float, diameter: float)
var actor: CombatSpriteAnimator
var slot: Node2D
var effect: AttackVFX
var spec: Dictionary = {}
var motion: String = ""
var home := Vector2.ZERO
var target := Vector2.ZERO
var elapsed: float = 0.0
var running: bool = false
var done: bool = false
var contact_sent: bool = false
var cancelled: bool = false
var _original_process: bool = true

func start(source: CombatSpriteAnimator, root_slot: Node2D, target_point: Vector2, motion_key: String) -> bool:
	if not source.play_attack_presentation(motion_key):
		return false
	actor = source
	# The authored windup already starts in bind pose; remove an inherited idle
	# blend so seeking and socket prediction sample the identical animation.
	actor.rig.play(motion_key, true, 0)
	slot = root_slot
	home = slot.global_position
	target = target_point
	motion = motion_key
	spec = actor.rig.motions[motion]
	_original_process = actor.is_processing()
	actor.set_process(false)
	actor.rig.scale.x = -1 if actor.flip_h != actor.rig.native_faces_left else 1
	effect = AttackVFX.new()
	add_child(effect)
	effect.setup(actor, target, home, motion)
	process_priority = 10
	running = true
	sample(0)
	return true

func _process(delta: float) -> void:
	if not running or done:
		return
	if not is_instance_valid(actor) or not is_instance_valid(slot) or not is_instance_valid(actor.rig) or actor.rig.state != motion:
		cancelled = true
		finish()
		return
	sample(elapsed + delta * maxf(0.05, actor.animation_speed / 10.0))
	if elapsed >= float(spec["impact"]) / float(spec["fps"]) and not contact_sent:
		contact_sent = true
		actor.rig.impact_reached.emit()
		contact_reached.emit()
	if elapsed >= duration():
		actor.rig.motion_finished.emit(motion)
		finish()

func duration() -> float:
	return float(spec.get("frames", 1)) / float(spec.get("fps", 24))

func sample(seconds: float) -> void:
	elapsed = clampf(seconds, 0, duration())
	if actor.rig.state != motion:
		actor.rig.play(motion, true, 0)
		actor.current_state = CombatSpriteAnimator.STATE_ATTACK
	actor.rig.seek_time(elapsed)
	actor.current_frame_in_anim = mini(int(elapsed * float(spec["fps"])), int(spec["frames"]) - 1)
	slot.global_position = MoveChoreography.position_at(actor, target, home, elapsed, spec)
	effect.sample(elapsed)
	_emit_environment_light()

# Select the strongest explicitly tagged colored glow, never generic smoke or
# white sparks. Coordinates are converted from the VFX canvas to world space.
func _emit_environment_light() -> void:
	var best: float = 0.0
	var chosen: Dictionary = {}
	for command in effect.commands:
		if not bool(command.get("environment_light", false)):
			continue
		var color: Color = command["color"]
		var spread: float = maxf(color.r, maxf(color.g, color.b)) - minf(color.r, minf(color.g, color.b))
		if spread > 0.08 and color.a > best:
			best = color.a
			chosen = command
	if chosen.is_empty():
		environment_light_sampled.emit(Color.WHITE, Vector2.ZERO, 0.0, 0.0)
	else:
		var size: Vector2 = chosen["size"]
		environment_light_sampled.emit(chosen["color"], effect.to_global(chosen["position"]), clampf(best, 0.0, 1.0), maxf(size.x, size.y))

func wait_for_contact() -> bool:
	while not contact_sent and not done and is_inside_tree():
		await get_tree().process_frame
	return contact_sent and not cancelled

func wait_for_completion() -> void:
	while not done and is_inside_tree():
		await get_tree().process_frame

func finish() -> void:
	if done:
		return
	done = true
	running = false
	_restore()
	if is_instance_valid(effect):
		effect.hide()
	completed.emit()

func _restore() -> void:
	if is_instance_valid(slot):
		slot.global_position = home
	if is_instance_valid(actor):
		if is_instance_valid(actor.rig) and actor.rig.state == motion:
			actor.rig.play("idle", true, 0.1)
			actor.current_state = CombatSpriteAnimator.STATE_IDLE
		actor.set_process(_original_process)

func _exit_tree() -> void:
	_restore()
