extends Node2D
## Draws the native-sampled spectral hand in attack-local space.
const FINGERS := 5
const JOINTS := 6
const STRIDE := 4
var _packet := PackedFloat32Array()
var _unit := 1.0
var _mobile := false

func configure(mobile: bool) -> void:
	_mobile = mobile
	z_index = 2

func sample(packet: PackedFloat32Array, unit: float) -> void:
	if packet.size() != FINGERS * JOINTS * STRIDE or not is_finite(unit) or unit <= 0.0:
		clear()
		return
	_packet = packet
	_unit = clampf(unit, 0.2, 4.0)
	queue_redraw()

func clear() -> void:
	if not _packet.is_empty():
		_packet = PackedFloat32Array()
		queue_redraw()

func _draw() -> void:
	if _packet.size() != FINGERS * JOINTS * STRIDE:
		return
	for finger in range(FINGERS):
		if _mobile and finger == 1:
			continue
		for joint in range(JOINTS - 1):
			var i := (finger * JOINTS + joint) * STRIDE
			var j := i + STRIDE
			var start := Vector2(_packet[i], _packet[i + 1]) * _unit
			var end := Vector2(_packet[j], _packet[j + 1]) * _unit
			var width := maxf(0.0, _packet[i + 2]) * _unit
			var alpha := clampf(_packet[i + 3], 0.0, 1.0)
			if not is_finite(start.x) or not is_finite(start.y) or not is_finite(end.x) or not is_finite(end.y) or not is_finite(width):
				continue
			if width < 0.05 or alpha < 0.01 or start.distance_squared_to(end) < 0.001:
				continue
			# Dark outline, translucent spectral body, narrow etched glint.
			draw_line(start, end, Color(0.08, 0.12, 0.12, alpha * 0.48), width * 1.9, true)
			draw_line(start, end, Color(0.30, 0.66, 0.46, alpha * 0.62), width, true)
			draw_line(start, end, Color(0.72, 0.93, 0.67, alpha * 0.58), maxf(0.7, width * 0.19), true)
			if joint == JOINTS - 2:
				draw_circle(end, maxf(0.7, width * 0.22), Color(0.74, 0.96, 0.70, alpha * 0.75), true, -1.0, true)
