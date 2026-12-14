extends Control
## Ten elemental contact studies, also sampled by the combat VFX adapter.
## Native motion, Godot drawing; no damage, timing, targeting or save mutation.
const COUNT := 24
const DURATION := 0.8
const COLORS := [Color("ff6422"), Color("39c9f0"), Color("a1efff"), Color("c4b0ff"), Color("bd8b52"), Color("e0c0ff"), Color("ad59c9"), Color("ff9b46"), Color("70f5e3"), Color("88e6b2")]
var style := 0
var force_fallback := false
var elapsed := 0.0
var _native: RefCounted

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not force_fallback and ClassDB.class_exists("NemsisCampaignFX"):
		var candidate := ClassDB.instantiate("NemsisCampaignFX") as RefCounted
		if candidate and candidate.has_method("sample_elemental_impact"):
			_native = candidate
	queue_redraw()

func _process(delta: float) -> void:
	if elapsed < DURATION:
		elapsed = minf(elapsed + maxf(delta, 0.0), DURATION)
		queue_redraw()

func _draw() -> void:
	var unit := minf(size.x, size.y) / 500.0
	if unit <= 0.0 or elapsed >= DURATION:
		return
	var t := clampf(elapsed / DURATION, 0.0, 1.0)
	var fade := pow(1.0 - t, 1.7)
	var travel := 1.0 - (1.0 - t) * (1.0 - t)
	var center := size * Vector2(0.5, 0.53)
	var radius := 130.0 * unit
	var tint: Color = COLORS[clampi(style, 0, 9)]
	var points := PackedFloat32Array()
	if _native:
		points = _native.call("sample_elemental_impact", t, style, COUNT)
	if points.size() != COUNT * 4:
		points = _fallback(t)
	# Primary shape is staged independently for each element.
	match style:
		0:
			# The crown twists and deforms rather than moving a flame image.
			for i: int in range(9):
				var angle := TAU * float(i) / 9.0
				var direction := Vector2.from_angle(angle)
				var side := direction.orthogonal()
				var width := radius * (0.05 + 0.04 * fade)
				var tip := center + direction * radius * (0.18 + 0.55 * travel) + side * sin(t * 15.0 + i) * 8.0 * unit
				var tongue := PackedVector2Array([center + side * width, tip, center - side * width])
				draw_colored_polygon(tongue, Color(1.0, 0.20 + 0.15 * fade, 0.01, fade * 0.42))
		1:
			# A water crown curls upward and falls away.
			for i: int in range(7):
				var a := PI + PI * float(i) / 6.0
				var tip := center + Vector2.from_angle(a) * radius * (0.3 + 0.6 * travel)
				var mid := center.lerp(tip, 0.55) + Vector2(0, -12.0 * unit * travel)
				draw_line(center, mid, Color(tint, fade * 0.55), 6.0 * unit, true)
				draw_line(mid, tip, Color(0.75, 0.97, 1.0, fade), 2.0 * unit, true)
		2:
			# Faceted ice splinters open radially.
			for i: int in range(8):
				var dir := Vector2.from_angle(TAU * float(i) / 8.0)
				var side := dir.orthogonal() * radius * 0.07
				var tip := center + dir * radius * (0.2 + travel * 0.75)
				draw_colored_polygon(PackedVector2Array([center + side, tip, center - side]), Color(0.68, 0.92, 1.0, fade * 0.6))
		3:
			# Forks twitch during the first frames, then clear.
			for i: int in range(7):
				var dir := Vector2.from_angle(TAU * float(i) / 7.0)
				var end := center + dir * radius * (0.2 + travel * 0.7)
				var mid := center.lerp(end, 0.5) + dir.orthogonal() * sin(float(i) * 9.0 + t * 30.0) * (1.0 - t) * 15.0 * unit
				draw_line(center, mid, Color(tint, fade), 3.0 * unit, true)
				draw_line(mid, end, Color(0.95, 0.92, 1.0, fade), 1.8 * unit, true)
		4:
			# A compressed ground ellipse and jagged rising rock edges.
			draw_set_transform(center, 0.0, Vector2(1.0, 0.25))
			draw_arc(Vector2.ZERO, radius * (0.15 + travel * 0.8), 0.0, TAU, 48, Color(tint, fade), 4.0 * unit, true)
			draw_set_transform(Vector2.ZERO)
			for i: int in range(5):
				var x := (float(i) - 2.0) * 0.18 * radius
				var spike := PackedVector2Array([center + Vector2(x - 12.0 * unit, 0), center + Vector2(x, -radius * travel * (0.3 + 0.08 * float(i % 3))), center + Vector2(x + 12.0 * unit, 0)])
				draw_colored_polygon(spike, Color(0.52, 0.36, 0.23, fade * 0.8))
		5:
			# Orbiting incomplete halos, not a solid full-screen flash.
			for i: int in range(3):
				var a := float(i) * TAU / 3.0 + t * 2.8
				draw_arc(center, radius * (0.2 + travel * 0.7), a, a + 1.1, 24, Color(tint, fade), 2.0 * unit, true)
		6:
			# Umbra pulls inward instead of exploding outward.
			var r := radius * (0.8 - travel * 0.6)
			draw_circle(center, r * 0.55, Color(0.11, 0.02, 0.17, fade * 0.6))
			for i: int in range(3):
				var a := float(i) * TAU / 3.0 - t * 3.2
				draw_arc(center, r, a, a + 1.2, 24, Color(tint, fade), 3.0 * unit, true)
		7:
			# Mecha uses angular crosshair fragments and short sparks.
			var r := radius * (0.15 + travel * 0.7)
			for i: int in range(4):
				var dir := Vector2.from_angle(PI * 0.25 + float(i) * PI * 0.5)
				draw_line(center + dir * r * 0.55, center + dir * r, Color(tint, fade), 4.0 * unit, true)
		8:
			# Rotating prism rays fracture into facets.
			for i: int in range(6):
				var dir := Vector2.from_angle(TAU * float(i) / 6.0 + t * 0.7)
				var p := center + dir * radius * (0.2 + travel * 0.55)
				var side := dir.orthogonal() * 7.0 * unit
				draw_colored_polygon(PackedVector2Array([center, p + side, p + dir * 12.0 * unit, p - side]), Color(0.45, 0.95, 0.88, fade * 0.65))
		9:
			# Upward grave wisps curl away from a dim broken ring.
			for i: int in range(4):
				var a := float(i) * PI * 0.5 + t
				draw_arc(center + Vector2(0, -t * 22.0 * unit), radius * (0.2 + travel * 0.5), a, a + 0.65, 20, Color(tint, fade * 0.65), 2.0 * unit, true)
	_draw_secondary(center, radius, unit, t, fade, travel, tint)
	for i: int in range(COUNT):
		var j := 4 * i
		var point := center + Vector2(points[j], points[j + 1]) * radius
		var alpha := points[j + 2]
		var r := (3.0 + points[j + 3] * 4.0) * unit
		var direction := (point - center).normalized()
		if style in [2, 8]:
			var side := direction.orthogonal() * r * 0.55
			draw_colored_polygon(PackedVector2Array([point + direction * r * 1.6, point + side, point - direction * r, point - side]), Color(tint, alpha * 0.85))
		elif style in [3, 7]:
			draw_line(point - direction * r, point + direction * r * 1.6, Color(tint, alpha), 2.0 * unit, true)
		elif style == 4:
			var debris := Rect2(point - Vector2.ONE * r * 0.5, Vector2.ONE * r)
			draw_rect(debris, Color(tint, alpha * 0.85))
		elif style == 1 or style == 9:
			draw_arc(point, r, 0.0, TAU, 12, Color(tint, alpha * 0.7), 1.5 * unit, true)
		else:
			draw_circle(point, r * 0.65, Color(tint, alpha * 0.8))
	var flash := maxf(0.0, 1.0 - t * 12.0)
	if style != 6 and style != 9:
		draw_circle(center, 12.0 * unit * flash, Color(1.0, 0.96, 0.8, flash * 0.7))

# Secondary motion is local and short-lived; these are still review prototypes.
func _draw_secondary(center: Vector2, radius: float, unit: float, t: float, fade: float, travel: float, tint: Color) -> void:
	match style:
		0:
			# Cinders rise at unequal speeds after the main flame tongues.
			for i: int in range(7):
				var dx := sin(float(i) * 7.0 + t * 3.0) * (0.08 + 0.03 * float(i % 3))
				var pos := center + Vector2(dx, -0.12 - t * (0.35 + 0.07 * float(i % 4))) * radius
				draw_line(pos, pos + Vector2(0, (4.0 + float(i % 3) * 2.0) * unit), Color(1.0, 0.47, 0.12, fade * 0.7), 1.5 * unit, true)
		1:
			# Concentric low ripples lag the upward splash.
			draw_set_transform(center + Vector2(0, radius * 0.12), 0.0, Vector2(1.0, 0.22))
			for ring: int in range(2):
				var phase := clampf((t - float(ring) * 0.14) / 0.86, 0.0, 1.0)
				if phase > 0.0:
					draw_arc(Vector2.ZERO, radius * (0.16 + 0.72 * phase), 0.0, TAU, 48, Color(tint, (1.0 - phase) * 0.55), 2.0 * unit, true)
			draw_set_transform(Vector2.ZERO)
		2:
			# Fine cracks extend in staggered, angular segments.
			for i: int in range(5):
				var dir := Vector2.from_angle(float(i) * TAU / 5.0 + 0.2)
				var mid := center + dir * radius * travel * 0.35
				var end := center + dir * radius * travel * 0.65 + dir.orthogonal() * 8.0 * unit
				draw_line(center, mid, Color(0.83, 0.98, 1.0, fade * 0.7), 1.2 * unit, true)
				draw_line(mid, end, Color(tint, fade * 0.6), 1.2 * unit, true)
		3:
			# Brief perpendicular branches, fading earlier than the body.
			var branch_fade := pow(maxf(0.0, 1.0 - t * 2.5), 2.0)
			for i: int in range(4):
				var dir := Vector2.from_angle(float(i) * PI * 0.5 + 0.25)
				var joint := center + dir * radius * travel * 0.43
				draw_line(joint, joint + (dir + dir.orthogonal() * 0.8) * radius * travel * 0.25, Color(0.9, 0.87, 1.0, branch_fade), 1.5 * unit, true)
		4:
			# Settling dust is deliberately dimmer than the raised earth.
			for i: int in range(6):
				var side := -1.0 if i % 2 == 0 else 1.0
				var pos := center + Vector2(side * (0.16 + travel * (0.25 + float(i % 3) * 0.1)), -sin(PI * t) * (0.08 + float(i % 3) * 0.04)) * radius
				draw_circle(pos, (4.0 + float(i % 3) * 2.0) * unit * (0.7 + t), Color(0.48, 0.35, 0.25, fade * 0.22))
		5:
			# Aether pinpricks orbit in the opposite direction to the halos.
			for i: int in range(5):
				var dir := Vector2.from_angle(float(i) * TAU / 5.0 - t * 2.0)
				var pos := center + dir * radius * (0.25 + travel * 0.48)
				draw_line(pos - Vector2(3, 0) * unit, pos + Vector2(3, 0) * unit, Color(1.0, 0.94, 1.0, fade * 0.8), unit, true)
				draw_line(pos - Vector2(0, 3) * unit, pos + Vector2(0, 3) * unit, Color(1.0, 0.94, 1.0, fade * 0.8), unit, true)
		6:
			# Short spiralling filaments are drawn inward, not outward.
			for i: int in range(4):
				var angle := float(i) * TAU / 4.0 - t * 3.2
				var outer := center + Vector2.from_angle(angle) * radius * (0.85 - 0.55 * travel)
				var inner := center + Vector2.from_angle(angle - 0.35) * radius * (0.48 - 0.35 * travel)
				draw_line(outer, inner, Color(tint, fade * 0.5), 2.0 * unit, true)
		7:
			# Mechanical corner brackets retract as the impact clears.
			var extent := radius * (0.3 + travel * 0.45)
			for side: float in [-1.0, 1.0]:
				for vertical: float in [-1.0, 1.0]:
					var corner := center + Vector2(side, vertical) * extent * 0.65
					draw_line(corner, corner - Vector2(side * 10.0, 0) * unit, Color(tint, fade * 0.7), 2.0 * unit, true)
					draw_line(corner, corner - Vector2(0, vertical * 10.0) * unit, Color(tint, fade * 0.7), 2.0 * unit, true)
		8:
			# Separated glints refract along the perimeter.
			for i: int in range(6):
				var dir := Vector2.from_angle(float(i) * TAU / 6.0 + t * 0.7)
				var pos := center + dir * radius * (0.28 + travel * 0.55)
				draw_line(pos - dir.orthogonal() * 5.0 * unit, pos + dir.orthogonal() * 5.0 * unit, Color(0.88, 1.0, 1.0, fade * 0.65), 1.3 * unit, true)
		9:
			# Ghostly small arcs drift upward at different rates.
			for i: int in range(5):
				var pos := center + Vector2(sin(float(i) * 4.0 + t * 2.0) * 0.24, -0.1 - t * (0.24 + float(i % 3) * 0.1)) * radius
				draw_arc(pos, (4.0 + float(i % 3) * 2.0) * unit, t * 2.0, t * 2.0 + PI, 16, Color(tint, fade * 0.5), 1.4 * unit, true)

func _fallback(t: float) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	var travel := 1.0 - (1.0 - t) * (1.0 - t)
	var fade := pow(1.0 - t, 1.7)
	for i: int in range(COUNT):
		var seed := float(i) / float(COUNT)
		var angle := seed * TAU + float(i % 3) * 0.07
		var spread := 0.45 + 0.12 * float(i % 5)
		var point := Vector2.ZERO
		match style:
			0:
				point = Vector2(cos(angle) * spread * travel, sin(angle) * spread * travel - 0.38 * t)
			1:
				var a := PI + PI * seed
				point = Vector2(cos(a) * spread * travel, sin(a) * spread * travel + 0.65 * t * t)
			2:
				point = Vector2(cos(angle) * spread * travel, sin(angle) * spread * travel * 0.8)
			3:
				var jag := sin(float(i) * 17.0 + t * 26.0) * 0.07 * (1.0 - t)
				point = Vector2(cos(angle) * spread * travel + jag, sin(angle) * spread * travel - jag)
			4:
				var a := PI + PI * seed
				point = Vector2(cos(a) * spread * travel, sin(a) * spread * travel + 0.80 * t * t)
			5:
				var a := angle + t * 2.8
				point = Vector2(cos(a) * spread * travel, sin(a) * spread * travel - 0.18 * t)
			6:
				var r := spread * (1.0 - travel)
				var a := angle - t * 3.2
				point = Vector2(cos(a) * r, sin(a) * r * 0.8)
			7:
				point = Vector2(cos(angle) * spread * travel * 1.15, sin(angle) * spread * travel * 0.7 + 0.30 * t * t)
			8:
				var a := angle + t * 0.7
				point = Vector2(cos(a) * spread * travel, sin(a) * spread * travel * 0.85)
			_:
				point = Vector2(cos(angle + t * 2.0) * spread * travel, sin(angle + t * 2.0) * spread * travel * 0.55 - 0.48 * t)
		result.append_array(PackedFloat32Array([point.x, point.y, fade, (0.7 + 0.15 * float(i % 3)) * (1.0 - 0.4 * t)]))
	return result
