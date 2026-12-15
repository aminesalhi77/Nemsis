extends Node2D
## Faceted procedural fragments sampled by the attack-specific native kernel.
## The parent aligns the x axis from the attacker to the target and mirrors y
## for left-facing strikes. Coordinates are in unscaled visual-height units.
const STRIDE := 14
const MAX_FRAGMENTS := 46
var _packet := PackedFloat32Array()
var _unit := 1.0
var _mobile := false

func configure(mobile: bool) -> void:
	_mobile = mobile
	z_index = 2

func sample(packet: PackedFloat32Array, unit: float) -> void:
	if not is_finite(unit) or unit <= 0.0 or packet.size() != MAX_FRAGMENTS * STRIDE:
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
	if _packet.size() != MAX_FRAGMENTS * STRIDE:
		return
	for index in range(MAX_FRAGMENTS):
		# Preserve the leading wave on lower detail; thin only secondary shards.
		if _mobile and index >= 18 and index % 2 == 1:
			continue
		var offset := index * STRIDE
		var opacity := clampf(_packet[offset + 5], 0.0, 1.0)
		if opacity <= 0.01:
			continue
		var center := Vector2(_packet[offset], _packet[offset + 1]) * _unit
		var width := _packet[offset + 2] * _unit
		var height := _packet[offset + 3] * _unit
		var angle := _packet[offset + 4]
		var heat := clampf(_packet[offset + 6], 0.0, 1.0)
		var kind := int(_packet[offset + 7])
		if not is_finite(center.x) or not is_finite(center.y) or not is_finite(width) or not is_finite(height) or not is_finite(angle):
			continue
		if width <= 0.05 or height <= 0.05:
			continue
		_draw_fragment(center, width, height, angle, opacity, heat, kind, offset)

func _draw_fragment(center: Vector2, width: float, height: float, angle: float, opacity: float, heat: float, kind: int, offset: int) -> void:
	# Irregular, convex silhouette with two differently lit planes. It is not a
	# repeated rectangular stamp; deterministic per-index proportions avoid
	# frame-to-frame randomness while keeping the cached draw pass bounded.
	var tip := Vector2(width * _packet[offset + 8], -height)
	var left := Vector2(-width * 0.5, -height * _packet[offset + 9])
	var right := Vector2(width * 0.5, -height * _packet[offset + 10])
	var bottom := Vector2(width * 0.06, height * 0.06)
	var facet := Vector2(width * _packet[offset + 11], -height * _packet[offset + 12])
	var transform := Transform2D(angle, center)
	var hull := PackedVector2Array([transform * left, transform * tip, transform * right, transform * bottom])
	var face_a := PackedVector2Array([transform * left, transform * tip, transform * facet, transform * bottom])
	var face_b := PackedVector2Array([transform * tip, transform * right, transform * bottom, transform * facet])
	var shadow := Color(0.13, 0.09, 0.08, opacity * 0.90)
	var cool_a := Color(0.31, 0.24, 0.21, opacity * 0.94)
	var cool_b := Color(0.48, 0.34, 0.25, opacity * 0.90)
	var hot_a := Color(0.87, 0.35, 0.10, opacity * 0.95)
	var hot_b := Color(1.00, 0.63, 0.25, opacity * 0.94)
	if kind == 2:
		cool_b = Color(0.58, 0.40, 0.28, opacity * 0.90)
	draw_colored_polygon(hull, shadow)
	draw_colored_polygon(face_a, cool_a.lerp(hot_a, heat * 0.58))
	var lit_face := cool_b.lerp(hot_b, heat * 0.67)
	lit_face.r *= _packet[offset + 13]
	lit_face.g *= _packet[offset + 13]
	lit_face.b *= _packet[offset + 13]
	draw_colored_polygon(face_b, lit_face)
	if heat > 0.05:
		var glint := Color(1.0, 0.82, 0.51, opacity * heat * 0.8)
		draw_line(transform * tip, transform * facet, glint, maxf(0.8, _unit * 1.1), true)
