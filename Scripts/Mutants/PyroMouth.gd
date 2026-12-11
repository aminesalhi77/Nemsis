extends Node2D
## Mouth interior is drawn between the original upper face and articulated jaw.
## It follows the jaw bone, and is invisible in the unmodified neutral pose.
var jaw: Bone2D
const HINGE := Vector2(350, 225)
const HEAD_JOINT := Vector2(400, 293)
const LIP: Array[Vector2] = [Vector2(350, 225), Vector2(369, 228), Vector2(390, 239), Vector2(411, 244), Vector2(437, 248), Vector2(460, 249), Vector2(484, 252), Vector2(510, 260), Vector2(526, 252)]

func _draw() -> void:
	if not is_instance_valid(jaw):
		return
	var angle: float = clampf(jaw.rotation, 0.0, 0.32)
	if angle < 0.005:
		return
	var shape := PackedVector2Array()
	for point in LIP:
		shape.append(point - HEAD_JOINT)
	for i in range(LIP.size() - 1, -1, -1):
		shape.append(HINGE + (LIP[i] - HINGE).rotated(angle) - HEAD_JOINT)
	draw_colored_polygon(shape, Color("220d0d"))
	# A warm tongue stays tucked inside the mouth instead of floating in front.
	if angle > 0.06:
		var center := Vector2(466, 253) - HEAD_JOINT
		var depth: float = (LIP[6] - HINGE).length() * sin(angle)
		draw_colored_polygon(PackedVector2Array([center + Vector2(-17, depth * 0.72), center + Vector2(3, depth * 0.48), center + Vector2(23, depth * 0.72)]), Color("ad4934"))
