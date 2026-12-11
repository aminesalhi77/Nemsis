extends RefCounted
## Inverse of the surface shader's small UV displacement, for props and glows.
## Iterative fixed-point mapping puts attachments on the continuously warped art.
static func _region(uv: Vector2, center: Vector2, radius: Vector2) -> float:
	var point: Vector2 = (uv - center) / radius
	return exp(-point.length_squared() * 2.0)

static func displacement(uv: Vector2, angles: Dictionary) -> Vector2:
	var result := Vector2.ZERO
	var torso: float = float(angles["torso_angle"])
	var head: float = float(angles["head_angle"])
	var pack: float = float(angles["pack_angle"])
	var left_arm: float = float(angles["left_arm_angle"])
	var right_arm: float = float(angles["right_arm_angle"])
	var left_claw: float = float(angles["left_claw_angle"])
	var right_claw: float = float(angles["right_claw_angle"])
	result += _region(uv, Vector2(.49, .48), Vector2(.34, .34)) * Vector2(torso * .032, -absf(torso) * .010)
	result += _region(uv, Vector2(.71, .25), Vector2(.28, .24)) * Vector2(head * .055, head * .018)
	result += _region(uv, Vector2(.26, .19), Vector2(.25, .22)) * Vector2(pack * .045, -pack * .018)
	result += _region(uv, Vector2(.16, .55), Vector2(.20, .32)) * Vector2(left_arm * .075, -left_arm * .022)
	result += _region(uv, Vector2(.78, .55), Vector2(.22, .31)) * Vector2(right_arm * .075, right_arm * .022)
	result += _region(uv, Vector2(.13, .73), Vector2(.17, .18)) * Vector2(left_claw * .035, left_claw * .012)
	result += _region(uv, Vector2(.82, .69), Vector2(.16, .18)) * Vector2(right_claw * .035, -right_claw * .012)
	return result

static func map_point(master_point: Vector2, size: Vector2, angles: Dictionary) -> Vector2:
	var source: Vector2 = master_point / size
	var display: Vector2 = source
	for i in range(6):
		display = source + displacement(display, angles)
	return display * size - Vector2(size.x * .5, size.y)
