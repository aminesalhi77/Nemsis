extends Node2D
## The native sampler owns timing and placement. This renderer draws a bounded
## set of translucent spectral wisps and fine motes, never gameplay objects.
const STRIDE := 8
const COUNT := 36
var _packet := PackedFloat32Array()
var _unit := 1.0
var _mobile := false

func configure(mobile: bool) -> void:
	_mobile = mobile
	z_index = 3

func sample(packet: PackedFloat32Array, unit: float) -> void:
	if packet.size() != COUNT * STRIDE or not is_finite(unit) or unit <= 0.0:
		clear()
		return
	_packet = packet
	_unit = clampf(unit, 0.2, 4.0)
	queue_redraw()

func clear() -> void:
	if _packet.is_empty():
		return
	_packet = PackedFloat32Array()
	queue_redraw()

func _draw() -> void:
	if _packet.size() != COUNT * STRIDE:
		return
	for index in range(COUNT):
		# The contact silhouette stays intact on mobile; thin secondary motes.
		if _mobile and index >= 20 and index % 2 == 1:
			continue
		var offset := index * STRIDE
		var alpha := clampf(_packet[offset + 3], 0.0, 1.0)
		if alpha <= 0.01:
			continue
		var center := Vector2(_packet[offset], _packet[offset + 1]) * _unit
		var size := _packet[offset + 2] * _unit
		var stretch := _packet[offset + 4]
		var angle := _packet[offset + 5]
		var hue := clampf(_packet[offset + 6], 0.0, 1.0)
		var kind := int(_packet[offset + 7])
		if not is_finite(center.x) or not is_finite(center.y) or not is_finite(size) or not is_finite(stretch) or not is_finite(angle):
			continue
		if size <= 0.05 or stretch <= 0.0:
			continue
		if kind == 2:
			_draw_mote(center, size, stretch, angle, alpha, hue)
		else:
			_draw_wisp(center, size, stretch, angle, alpha, hue)

func _draw_wisp(center: Vector2, size: float, stretch: float, angle: float, alpha: float, hue: float) -> void:
	# Layered teardrops with vertex-alpha falloff: each wisp is translucent at
	# its edges and elongated upwards; the C sampler animates sway and rise.
	var transform := Transform2D(angle, center)
	var radius := size * 0.5
	var length := size * stretch
	var tip := transform * Vector2(0.0, -length)
	var left := transform * Vector2(-radius, -length * 0.43)
	var right := transform * Vector2(radius, -length * 0.43)
	var base := transform * Vector2(0.0, length * 0.12)
	var mid := transform * Vector2(radius * 0.08, -length * 0.45)
	var cool := Color(0.26, 0.58, 0.39, 0.0)
	var center_color := Color(0.42 + hue * 0.12, 0.83 + hue * 0.08, 0.55 + hue * 0.10, alpha * 0.42)
	var soft := PackedColorArray([cool, cool, center_color])
	draw_polygon(PackedVector2Array([tip, left, mid]), soft)
	draw_polygon(PackedVector2Array([left, base, mid]), soft)
	draw_polygon(PackedVector2Array([base, right, mid]), soft)
	draw_polygon(PackedVector2Array([right, tip, mid]), soft)
	var core := Color(0.74, 0.98, 0.69, alpha * 0.28)
	draw_circle(mid, maxf(0.65, radius * 0.12), core, true, -1.0, true)

func _draw_mote(center: Vector2, size: float, stretch: float, angle: float, alpha: float, hue: float) -> void:
	var transform := Transform2D(angle, center)
	var points := PackedVector2Array([
		transform * Vector2(0.0, -size * stretch),
		transform * Vector2(-size * 0.30, 0.0),
		transform * Vector2(0.0, size * 0.50),
		transform * Vector2(size * 0.30, 0.0)
	])
	var color := Color(0.53 + hue * 0.15, 0.90, 0.53 + hue * 0.12, alpha * 0.75)
	draw_colored_polygon(points, color)
