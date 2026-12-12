extends Node2D
## A capsule is sampled from posed part transforms after rig synchronization.
## The same absolute time controls flight, catch, return and accents; no tweens.
const SURFACE_MAPPER = preload("res://Scripts/Mutants/CrowReactorSurfaceMapper.gd")
var active: bool = false
var variant: String = "flex"
var elapsed: float = 0.0
var pack := Vector2.ZERO
var left_hand := Vector2.ZERO
var right_hand := Vector2.ZERO
var mask := Vector2.ZERO

func sample(motion: String, at: float, parts: Dictionary) -> void:
	active = motion == "flex" and parts.has("pack") and parts.has("claws_l") and parts.has("claws_r")
	elapsed = at
	if active:
		pack = (parts["pack"] as Sprite2D).transform * Vector2(-5, -215)
		left_hand = (parts["claws_l"] as Sprite2D).transform * Vector2(0, -12)
		right_hand = (parts["claws_r"] as Sprite2D).transform * Vector2(0, -12)
	queue_redraw()

func sample_surface(motion: String, at: float, size: Vector2, angles: Dictionary, root_pose: Transform2D) -> void:
	active = motion == "flex" or motion == "flex_spark"
	variant = motion
	elapsed = at
	if active:
		pack = root_pose * SURFACE_MAPPER.map_point(Vector2(340, 95), size, angles)
		left_hand = root_pose * SURFACE_MAPPER.map_point(Vector2(110, 768), size, angles)
		right_hand = root_pose * SURFACE_MAPPER.map_point(Vector2(700, 713), size, angles)
		mask = root_pose * SURFACE_MAPPER.map_point(Vector2(590, 225), size, angles)
	queue_redraw()

func _flight(a: Vector2, b: Vector2, time: float, start: float, end: float, arc: float) -> Vector2:
	var u: float = clampf((time - start) / (end - start), 0.0, 1.0)
	var point: Vector2 = a.lerp(b, smoothstep(0.0, 1.0, u))
	point.y -= sin(u * PI) * arc
	return point

func _capsule_at(time: float) -> Vector2:
	var first_miss: Vector2 = left_hand + Vector2(35, -95)
	var rebound: Vector2 = right_hand + Vector2(-70, -105)
	if time < 1.7:
		return _flight(pack, first_miss, time, .55, 1.7, 95.0)
	if time < 2.8:
		return _flight(first_miss, rebound, time, 1.7, 2.8, 90.0)
	if time < 3.65:
		return _flight(rebound, right_hand, time, 2.8, 3.65, 42.0)
	if time < 4.85:
		return right_hand
	return _flight(right_hand, pack, time, 4.85, 6.45, 70.0)

func _draw() -> void:
	if not active:
		return
	if variant == "flex_spark":
		_draw_spark()
		return
	var visible: float = smoothstep(.5, .7, elapsed) * (1.0 - smoothstep(6.35, 6.6, elapsed))
	if visible > .001:
		var point: Vector2 = _capsule_at(elapsed)
		for i in range(3, 0, -1):
			var old_time: float = maxf(.55, elapsed - i * .07)
			var trail: Vector2 = _capsule_at(old_time)
			draw_circle(trail, 7.0 + i * 1.8, Color(.44, .95, .1, visible * .06 * (4 - i)))
		if elapsed >= 4.85 and elapsed < 6.45:
			# A reactor suction stream returns the capsule; the arm never needs
			# to detach or reach through the body to the rear-mounted tank.
			for i in range(1, 6):
				var u: float = float(i) / 6.0
				var spark: Vector2 = point.lerp(pack, u) + Vector2(sin(elapsed * 7.0 + i * 2.0) * 4.0, -sin(u * PI) * 18.0)
				draw_circle(spark, 2.0 + u * 2.0, Color(.65, 1.0, .25, visible * .36 * sin(u * PI)))
		draw_circle(point, 25.0, Color(.4, .95, .08, visible * .11))
		draw_set_transform(point, sin(elapsed * 3.0) * .22, Vector2.ONE)
		draw_rect(Rect2(-9, -19, 18, 38), Color(.14, .18, .12, visible), true)
		draw_rect(Rect2(-6, -12, 12, 24), Color(.55, .98, .15, visible * .92), true)
		draw_rect(Rect2(-9, -19, 18, 5), Color(.65, .67, .52, visible), true)
		draw_rect(Rect2(-9, 14, 18, 5), Color(.65, .67, .52, visible), true)
		draw_line(Vector2(-3, -8), Vector2(-3, 8), Color(.9, 1.0, .65, visible * .7), 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for event in [1.7, 2.8, 3.65]:
			var age: float = elapsed - event
			if age >= 0.0 and age < .38:
				for i in range(8):
					var ray := Vector2.from_angle(i * TAU / 8.0 + event)
					var at: Vector2 = point + ray * (12.0 + age * 50.0)
					draw_line(at, at + ray * 7.0, Color(.8, 1.0, .35, (1.0 - age / .38) * visible), 2.0, true)
	# Pressure release and retrieval accents apply only to the capsule variant;
	# the spark personality exits earlier through its own draw routine.
	var launch_age: float = elapsed - 0.55
	if launch_age >= 0.0 and launch_age < 0.65:
		var fade: float = 1.0 - launch_age / 0.65
		draw_arc(pack, 18.0 + launch_age * 80.0, 0.0, TAU, 32, Color(.68, 1.0, .31, fade * .55), 2.5, true)
		for i in range(10):
			var ray := Vector2.from_angle(float(i) * TAU / 10.0)
			var at: Vector2 = pack + ray * (18.0 + launch_age * (65.0 + float(i % 3) * 10.0))
			draw_line(at, at + ray * 10.0, Color(.86, 1.0, .48, fade * .7), 2.0, true)
	var return_age: float = elapsed - 6.45
	if return_age >= 0.0 and return_age < .8:
		var fade: float = 1.0 - return_age / .8
		draw_arc(pack, 12.0 + return_age * 55.0, 0.0, TAU, 32, Color(.65, 1.0, .28, fade * .6), 2.0, true)
		for i in range(6):
			var drift := Vector2(sin(i * 3.0 + elapsed * 2.0) * (8.0 + return_age * 15.0), -return_age * (18.0 + i * 4.0))
			draw_circle(pack + drift, 5.0 + return_age * 7.0, Color(.57, .82, .26, fade * .12))

# Spark positions are reconstructed from the current surface anchors and the
# preview clock, with no particles, random state, tweens or hidden cutouts.
func _spark_at(time: float) -> Vector2:
	var near_mask: Vector2 = mask + Vector2(100, -90)
	var left_target: Vector2 = left_hand + Vector2(95, -145)
	var right_target: Vector2 = right_hand + Vector2(-80, -150)
	if time < 1.5:
		return _flight(pack, near_mask, time, .55, 1.5, 55.0)
	if time < 2.65:
		return _flight(near_mask, left_target, time, 1.5, 2.65, 70.0)
	if time < 3.85:
		return _flight(left_target, right_target, time, 2.65, 3.85, 110.0)
	if time < 4.35:
		return _flight(right_target, (left_target + right_target) * .5, time, 3.85, 4.35, 45.0)
	if time < 5.2:
		return _flight((left_target + right_target) * .5, near_mask, time, 4.35, 5.2, 75.0)
	return _flight(near_mask, pack, time, 5.2, 6.8, 85.0)

func _draw_spark() -> void:
	var visible: float = smoothstep(.5, .75, elapsed) * (1.0 - smoothstep(6.65, 6.95, elapsed))
	if visible > .001:
		var point: Vector2 = _spark_at(elapsed)
		for i in range(1, 9):
			var old_time: float = maxf(.55, elapsed - float(i) * .075)
			var trail: Vector2 = _spark_at(old_time)
			var alpha: float = visible * (1.0 - float(i) / 9.0)
			draw_circle(trail, 4.0 + float(i) * 1.5, Color(.44, .95, .12, alpha * .12))
			if i % 2 == 0:
				draw_circle(trail + Vector2(sin(elapsed * 8.0 + i) * 8.0, cos(elapsed * 6.0 + i) * 6.0), 2.0, Color(1.0, .55, .12, alpha * .65))
		for i in range(4, 0, -1):
			draw_circle(point, 8.0 + i * 8.0, Color(.55, 1.0, .15, visible * .045))
		# Spark-only rotating electrical halo, reconstructed from the same clock.
		for arc_index in range(3):
			var angle: float = elapsed * (2.0 if arc_index % 2 == 0 else -2.0) + float(arc_index) * TAU / 3.0
			draw_arc(point, 15.0 + float(arc_index) * 6.0, angle, angle + 1.4, 16, Color(.72, 1.0, .32, visible * .55), 2.0, true)
		draw_circle(point, 5.0, Color(.88, 1.0, .56, visible))
		draw_line(point + Vector2(-10, 0), point + Vector2(10, 0), Color(.8, 1.0, .4, visible * .8), 2.0, true)
		draw_line(point + Vector2(0, -10), point + Vector2(0, 10), Color(.8, 1.0, .4, visible * .8), 2.0, true)
	for event in [.65, 4.35, 5.2]:
		var age: float = elapsed - event
		if age >= 0.0 and age < .65:
			var point: Vector2 = _spark_at(event)
			var fade: float = 1.0 - age / .65
			draw_arc(point, 10.0 + age * 75.0, 0.0, TAU, 32, Color(.7, 1.0, .3, fade * .65), 2.5, true)
			for i in range(8):
				var ray := Vector2.from_angle(float(i) * TAU / 8.0)
				var at: Vector2 = point + ray * (8.0 + age * 65.0)
				draw_line(at, at + ray * 8.0, Color(1.0, .7, .24, fade * .7), 2.0, true)
			if event == .65:
				for i in range(5):
					var drift := Vector2(sin(i * 4.0) * age * 25.0, -age * (25.0 + i * 7.0))
					draw_circle(pack + drift, 8.0 + age * 18.0, Color(.55, .8, .25, fade * .13))
