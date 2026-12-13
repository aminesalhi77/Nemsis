extends Node2D
## A small Line2D sampled from an authored weapon socket. Presentation only.
var _line: Line2D

func _ready() -> void:
	_line = Line2D.new()
	_line.default_color = Color(0.68, 0.91, 1.0, 0.34)
	_line.antialiased = true
	_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	add_child(_line)

func sample(actor: CombatSpriteAnimator, motion: String, seconds: float, spec: Dictionary) -> void:
	if not is_instance_valid(_line):
		return
	_line.clear_points()
	visible = false
	if not is_instance_valid(actor) or not is_instance_valid(actor.rig) or not spec.has("equipment"):
		return
	var fps := float(spec.get("fps", 24.0))
	var frame := seconds * fps
	var start := float(spec.get("trail_start", spec.get("release", 0)))
	var end := float(spec.get("trail_end", spec.get("impact", 0)))
	var socket := str(spec.get("socket", ""))
	var point: Variant = spec.get("tip", [])
	if frame < start or frame > end or not actor.rig.bones.has(socket) or not point is Array or point.size() != 2:
		return
	var tip := Vector2(float(point[0]), float(point[1]))
	var first := maxf(start / fps, seconds - 4.0 / fps)
	if seconds - first < 0.001:
		return
	for i in range(6):
		var at := lerpf(first, seconds, float(i) / 5.0)
		var local_socket: Vector2 = actor.rig.socket_at(motion, at, socket, tip)
		_line.add_point(to_local(actor.rig.to_global(local_socket)))
	_line.width = maxf(1.0, actor.get_world_visual_height() * 0.012)
	visible = true
