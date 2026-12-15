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
	# return_end lets a clip keep its authored return while adding afterglow frames.
	var end: float = float(spec.get("return_end", spec["frames"]))
	var delivery: String = str(spec.get("delivery", "melee"))
	if delivery not in ["melee", "leap"]:
		return home
	var socket: Vector2 = actor.rig.socket_at(actor.rig.state, contact / fps, str(spec["socket"]), _vec(spec["tip"]))
	var offset: Vector2 = actor.rig.global_transform.basis_xform(socket)
	var destination: Vector2 = target - offset
	# Keep the world-space slot on its own floor row. Rig animation may still
	# express a leap, but weapon socket height must not lift the entire fighter.
	destination.y = home.y
	var start: float = float(spec.get("travel_start", 0))
	var advance: float = clampf((frame - start) / maxf(1, contact - start), 0, 1)
	var retreat: float = smoothstep(recover, end, frame)
	# Smooth travel begins at takeoff rather than snapping most of the distance
	# in the last few frames. The character's own rig supplies its acting.
	var eased := advance * advance * (3.0 - 2.0 * advance)
	return home.lerp(destination, eased).lerp(home, retreat)

static func _vec(value: Array) -> Vector2:
	return Vector2(float(value[0]), float(value[1]))
