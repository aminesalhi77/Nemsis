extends Node2D
## Reproducible, rig-clock sampled flames for the eat-fire personality action.
## Coordinates are in the Pyro master; the parent follows the matching bone.
var eyes_only: bool = false
var clock: float = 0.0
var intensity: float = 0.0

func sample(time: float, amount: float) -> void:
	clock = time
	intensity = amount
	queue_redraw()

func _draw() -> void:
	if intensity < 0.01:
		return
	if eyes_only:
		_eye_flame(Vector2(424, 210), 19.0, 0.0)
		_eye_flame(Vector2(522, 206), 8.0, 1.5)
		return
	# Licks rise at the edges and shoulders, revealing rather than hiding the
	# original art. Alternating phases keep the silhouette moving.
	var roots: Array[Vector2] = [Vector2(306, 424), Vector2(322, 363), Vector2(341, 325), Vector2(451, 325), Vector2(467, 376), Vector2(456, 435)]
	for i in range(roots.size()):
		var wave: float = sin(clock * 9.0 + float(i) * 2.3)
		var height: float = (27.0 + 13.0 * (0.5 + 0.5 * wave)) * intensity
		var width: float = 11.0 + 3.0 * sin(clock * 6.0 + i)
		var root: Vector2 = roots[i]
		var lean: float = sin(clock * 5.0 + i * 1.7) * 7.0
		var outer := PackedVector2Array([root + Vector2(-width, 4), root + Vector2(-width * .65, -height * .35), root + Vector2(lean, -height), root + Vector2(width * .65, -height * .4), root + Vector2(width, 4)])
		draw_colored_polygon(outer, Color(1.0, .22, .02, .38 * intensity))
		var inner := PackedVector2Array([root + Vector2(-width * .48, 3), root + Vector2(lean * .4, -height * .65), root + Vector2(width * .48, 3)])
		draw_colored_polygon(inner, Color(1.0, .75, .18, .52 * intensity))

func _eye_flame(center: Vector2, radius: float, phase: float) -> void:
	var flicker: float = .75 + .25 * sin(clock * 13.0 + phase)
	draw_circle(center, radius * 1.45, Color(1.0, .22, .02, .24 * intensity * flicker))
	draw_circle(center, radius * .72, Color(1.0, .7, .08, .72 * intensity))
	var tip: Vector2 = center + Vector2(sin(clock * 7.0 + phase) * radius * .3, -radius * (1.7 + .3 * flicker))
	draw_colored_polygon(PackedVector2Array([center + Vector2(-radius * .65, 0), tip, center + Vector2(radius * .65, 0)]), Color(1.0, .45, .04, .72 * intensity))
	draw_circle(center, radius * .32, Color(1.0, .96, .63, .9 * intensity))
