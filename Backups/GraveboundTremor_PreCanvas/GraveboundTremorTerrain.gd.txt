extends Node2D
## A deterministic set of individual markers and flying stone fragments.
## Coordinates arrive in local ground-axis units from the native sampler.
const STRIDE := 8
const MARKERS := 12
const OBJECTS := 36
var _packet := PackedFloat32Array()
var _unit := 1.0
var _mobile := false

func configure(mobile: bool) -> void:
	_mobile = mobile
	z_index = 2

func sample(packet: PackedFloat32Array, unit: float) -> void:
	if packet.size() != OBJECTS * STRIDE or not is_finite(unit) or unit <= 0.0:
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
	if _packet.size() != OBJECTS * STRIDE:
		return
	for index in range(OBJECTS):
		if _mobile and index >= MARKERS and index % 2 == 1:
			continue
		var i := index * STRIDE
		var opacity := clampf(_packet[i + 5], 0.0, 1.0)
		if opacity <= 0.01:
			continue
		var center := Vector2(_packet[i], _packet[i + 1]) * _unit
		var width := _packet[i + 2] * _unit
		var height := _packet[i + 3] * _unit
		var angle := _packet[i + 4]
		if not is_finite(center.x) or not is_finite(center.y) or not is_finite(width) or not is_finite(height) or not is_finite(angle):
			continue
		if width <= 0.05 or height <= 0.05:
			continue
		var glow := clampf(_packet[i + 6], 0.0, 1.0)
		if int(_packet[i + 7]) == 0:
			_draw_marker(center, width, height, angle, opacity, glow, index)
		else:
			_draw_chip(center, width, height, angle, opacity, glow)

func _draw_marker(center: Vector2, width: float, height: float, angle: float, opacity: float, glow: float, index: int) -> void:
	# Rounded, beveled grave stones with individually offset chips and runes.
	var tf := Transform2D(angle, center)
	var asymmetry := (-0.10 if index % 3 == 0 else (0.10 if index % 3 == 1 else 0.0)) * width
	var p0 := Vector2(-width * 0.50, 0.0)
	var p1 := Vector2(-width * 0.50, -height * 0.73)
	var p2 := Vector2(-width * 0.31 + asymmetry, -height * 0.94)
	var p3 := Vector2(width * 0.02 + asymmetry, -height)
	var p4 := Vector2(width * 0.34 + asymmetry, -height * 0.92)
	var p5 := Vector2(width * 0.50, -height * 0.72)
	var p6 := Vector2(width * 0.50, 0.0)
	var silhouette := PackedVector2Array([tf*p0,tf*p1,tf*p2,tf*p3,tf*p4,tf*p5,tf*p6])
	var side := PackedVector2Array([tf*p4,tf*p5,tf*p6,tf*Vector2(width*0.31,0.0),tf*Vector2(width*0.31,-height*0.68)])
	var face := Color(0.22,0.27,0.22,opacity * 0.96)
	var bevel := Color(0.10,0.15,0.13,opacity * 0.95)
	var edge := Color(0.40,0.49,0.35,opacity * 0.74)
	draw_colored_polygon(silhouette,face)
	draw_colored_polygon(side,bevel)
	draw_polyline(PackedVector2Array([tf*p1,tf*p2,tf*p3,tf*p4]),edge,maxf(0.7,_unit*1.1),true)
	var rune := Color(0.58,0.91,0.47,opacity*(0.20+0.75*glow))
	var rune_x := asymmetry * 0.25
	var top := tf*Vector2(rune_x,-height*0.70)
	var bottom := tf*Vector2(rune_x,-height*0.26)
	draw_line(top,bottom,rune,maxf(0.7,_unit*1.15),true)
	draw_line(tf*Vector2(rune_x-width*0.18,-height*0.51),tf*Vector2(rune_x+width*0.18,-height*0.51),rune,maxf(0.7,_unit*1.15),true)
	var fracture := Color(0.07,0.10,0.08,opacity*0.75)
	draw_polyline(PackedVector2Array([tf*Vector2(width*0.23,-height*0.87),tf*Vector2(width*0.13,-height*0.69),tf*Vector2(width*0.20,-height*0.60)]),fracture,maxf(0.7,_unit),true)

func _draw_chip(center: Vector2, width: float, height: float, angle: float, opacity: float, glow: float) -> void:
	var tf := Transform2D(angle,center)
	var stone := Color(0.23,0.30,0.23,opacity*0.9).lerp(Color(0.42,0.73,0.33,opacity*0.9),glow*0.42)
	var poly := PackedVector2Array([tf*Vector2(-width*0.5,0),tf*Vector2(-width*0.24,-height*0.75),tf*Vector2(width*0.18,-height),tf*Vector2(width*0.5,-height*0.25),tf*Vector2(width*0.22,height*0.08)])
	draw_colored_polygon(poly,stone)
