extends RefCounted
class_name MoveChoreography
## Absolute, scrub-safe delivery. No damage, status, movement gameplay or tweens.

static func contact_point(target: CombatSpriteAnimator, delivery: String) -> Vector2:
	var height: float = target.get_world_visual_height()
	return target.global_position + Vector2(0, 0 if delivery in ["ground_wave", "leap"] else -height * 0.53)

static func aim_point(actor: CombatSpriteAnimator, target: CombatSpriteAnimator, motion: String) -> Vector2:
	var spec: Dictionary = actor.rig.motions[motion]
	if str(spec["delivery"]) != "melee":
		return contact_point(target, str(spec["delivery"]))
	# Meet the target at the weapon's authored strike height. This keeps feet on
	# the destination floor instead of sinking/lifting the body to a fixed HUD-y.
	var socket: Vector2 = actor.rig.socket_at(motion, float(spec["impact"]) / float(spec["fps"]), str(spec["socket"]), _vec(spec["tip"]))
	var offset: Vector2 = actor.rig.global_transform.basis_xform(socket)
	return target.global_position + Vector2(0, offset.y)

static func position_at(actor: CombatSpriteAnimator, target: Vector2, home: Vector2, seconds: float, spec: Dictionary) -> Vector2:
	var fps: float = float(spec.get("fps", 24))
	var frame: float = seconds * fps
	var contact: float = float(spec["impact"])
	var recover: float = float(spec.get("recover", contact + 5))
	var end: float = float(spec["frames"])
	var delivery: String = str(spec.get("delivery", "melee"))
	if delivery not in ["melee", "leap"]:
		return home
	var socket: Vector2 = actor.rig.socket_at(actor.rig.state, contact / fps, str(spec["socket"]), _vec(spec["tip"]))
	var offset: Vector2 = actor.rig.global_transform.basis_xform(socket)
	var destination: Vector2 = target - offset
	var start: float = float(spec.get("travel_start", 0))
	var advance: float = clampf((frame - start) / maxf(1, contact - start), 0, 1)
	var retreat: float = smoothstep(recover, end, frame)
	var point: Vector2 = home.lerp(destination, advance * advance * advance).lerp(home, retreat)
	if delivery == "leap":
		var apex: float = float(spec.get("apex", (start + contact) * 0.5))
		var air: float = smoothstep(start, apex, frame) if frame < apex else 1.0 - smoothstep(apex, contact, frame)
		# Lateral travel starts on takeoff, not only in the last diving frames.
		point = home.lerp(destination, smoothstep(start, contact, frame)).lerp(home, retreat)
		point.y -= actor.get_world_visual_height() * 1.1 * air
	return point

static func _vec(value: Array) -> Vector2:
	return Vector2(float(value[0]), float(value[1]))
