extends SceneTree
## Real Godot skeleton/skin/clock checks; not a graphical render approval.
const Referee = preload("res://Scripts/Presentation/RefereeRig.gd")
var assertions: int = 0
var failures: int = 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	assertions += 1
	if ok: print("PASS: " + message)
	else:
		failures += 1
		push_error("FAIL: " + message)

func _run() -> void:
	var rig := Referee.new()
	root.add_child(rig)
	rig.set_process(false)
	await process_frame
	check(rig.skeleton is Skeleton2D and rig.bones.size() == 14, "independent native Skeleton2D with root + thirteen articulated bones")
	check(rig.player is AnimationPlayer and rig.player.has_animation("watch_idle"), "watch idle is a native AnimationPlayer clip, not sheet playback")
	check(rig.layers.size() == 3, "rider, mechanical deck and thruster have separate native skin layers")
	check(rig.data["authoring"]["rest_alpha_partition_exact"], "authoring source regions partition the cleaned master exactly at bind")
	for name in rig.layers:
		var skin: Polygon2D = rig.layers[name]
		check(skin.texture != null and skin.texture.get_size() == Vector2(1056,1056), name + " texture imports with transparent export padding")
		check(skin.get_node(skin.skeleton) == rig.skeleton, name + " binds to the actual native skeleton")
		var normalized: bool = true
		var references_valid: bool = true
		for i in range(skin.polygon.size()):
			var total: float = 0
			var influences: int = 0
			for j in range(skin.get_bone_count()):
				var weight: float = skin.get_bone_weights(j)[i]
				total += weight
				if weight > 0: influences += 1
				references_valid = references_valid and skin.get_node(skin.skeleton).get_node(skin.get_bone_path(j)) is Bone2D
			normalized = normalized and absf(total - 1.0) < 0.000002 and influences <= 4
		check(normalized and references_valid, name + " skin uses normalized <=four bone influences and valid Bone2D paths")
		var triangulated: bool = true
		for triangle in skin.polygons:
			triangulated = triangulated and triangle.size() == 3
			for index in triangle: triangulated = triangulated and index >= 0 and index < skin.polygon.size()
		check(triangulated, name + " authored triangles reference valid vertices")
	# Bind transforms match texture-space points even if rig is placed/scaled.
	rig.position = Vector2(280,510)
	rig.scale = Vector2.ONE * 0.42
	rig.show_bind_pose(true)
	var restored: bool = true
	for name in rig.layers:
		var skin: Polygon2D = rig.layers[name]
		for i in range(skin.polygon.size()):
			restored = restored and rig.skin_vertex(name,i).distance_to(skin.polygon[i]) < 0.002
	check(restored, "bind mesh matches approved texture coordinates under scene translation/scale")
	rig.show_bind_pose(false)
	rig.seek(0)
	var initial_points: Dictionary = rig.bone_points()
	rig.seek(1)
	var moving_points: Dictionary = rig.bone_points()
	check(initial_points["head"].distance_to(moving_points["head"]) > 3, "head visibly participates in breathing/scanning instead of a frozen cutout")
	check(absf((rig.bones["free_forearm"] as Bone2D).rotation) > 0.05, "free forearm has independent gestural movement")
	check(absf((rig.bones["coat_left"] as Bone2D).rotation) > 0.02 and absf((rig.bones["coat_right"] as Bone2D).rotation) > 0.02, "both split coat panels have separate secondary motion")
	check(absf((rig.bones["deck"] as Bone2D).rotation) > 0.005 and absf((rig.bones["pelvis"] as Bone2D).rotation + (rig.bones["deck"] as Bone2D).rotation) < 0.001, "deck tilts independently while rider pelvis counterbalances")
	# Full loop: sole mesh vertices are exclusively deck-bound; no foot sliding.
	var rider: Polygon2D = rig.layers["rider"]
	var contacts: Array[int] = []
	for contact in rig.data["authoring"]["boot_contacts"]:
		var point := Vector2(contact[0],contact[1]) - rig.origin
		var best: int = 0
		for i in range(rider.polygon.size()):
			if rider.polygon[i].distance_squared_to(point) < rider.polygon[best].distance_squared_to(point): best = i
		contacts.append(best)
	var feet_locked: bool = true
	var finite_mesh: bool = true
	var no_foldovers: bool = true
	var mic_safe: bool = true
	for frame in range(65):
		rig.seek(float(frame) / 16.0)
		for index in contacts:
			feet_locked = feet_locked and rig.skin_vertex("rider",index).distance_to(rig.deck_point(rider.polygon[index])) < 0.003
		var points: Dictionary = rig.bone_points()
		mic_safe = mic_safe and points["mic_hand"].distance_to(points["head"]) < 150
		for name in rig.layers:
			var skin: Polygon2D = rig.layers[name]
			var deformed := PackedVector2Array()
			for i in range(skin.polygon.size()):
				var point: Vector2 = rig.skin_vertex(name,i)
				finite_mesh = finite_mesh and point.is_finite()
				deformed.append(point)
			for triangle in skin.polygons:
				var a: Vector2 = deformed[triangle[1]] - deformed[triangle[0]]
				var b: Vector2 = deformed[triangle[2]] - deformed[triangle[0]]
				no_foldovers = no_foldovers and a.cross(b) > 0.01
	check(feet_locked, "both boot contact meshes follow deck exactly throughout sampled idle loop")
	check(mic_safe, "microphone grip stays near face through the authored breathing envelope")
	check(finite_mesh and no_foldovers, "all occupied native mesh triangles stay finite and non-folded across loop")
	rig.seek(0)
	var start: Dictionary = rig.bone_points()
	rig.seek(4)
	var end: Dictionary = rig.bone_points()
	var seamless: bool = true
	for key in start: seamless = seamless and start[key].distance_to(end[key]) < 0.003
	check(seamless, "watch idle returns to the exact start pose at four-second seam")
	rig.play_idle()
	rig.paused = true
	rig.advance_pose(0.5)
	check(is_zero_approx(rig.elapsed), "pause stops animation clock")
	rig.paused = false
	rig.speed = 2
	rig.advance_pose(0.5)
	check(is_equal_approx(rig.elapsed,1), "2x speed advances same body/deck/secondary clock")
	rig.seek(1)
	var half: Dictionary = rig.bone_points()
	rig.play_idle()
	rig.speed = 0.5
	rig.advance_pose(2)
	check(half["head"].distance_to(rig.bone_points()["head"]) < 0.003, "0.5x playback reaches identical sampled pose")
	var glow: Polygon2D = rig.layers["thruster"]
	rig.seek(0)
	var bright: float = glow.modulate.a
	rig.seek(1)
	check(glow.modulate.a < bright and glow.modulate.a >= 0.75, "existing thruster paint pulses independently without added silhouette")
	rig.queue_free()
	await process_frame
	# F6 scene itself must instantiate and drive the real rig, not a fake packet.
	var studio: Control = (load("res://Scenes/Dev/RefereeStudio.tscn") as PackedScene).instantiate()
	root.add_child(studio)
	await process_frame
	check(studio.get("rig") is ArenaRefereeRig and studio.get("arena_preview") is ArenaRefereeRig, "review scene uses the same real rig for large and arena-size views")
	var preview: ArenaRefereeRig = studio.get("arena_preview")
	check(is_equal_approx(preview.scale.x * preview.visible_height,110), "review includes honest 110px arena-size preview")
	studio.call("_step")
	check((studio.get("rig") as ArenaRefereeRig).paused, "single-step control leaves review paused")
	studio.queue_free()
	await process_frame
	print("REFEREE RIG TESTS: %s (%d assertions, %d failures)" % ["PASS" if failures == 0 else "FAIL", assertions, failures])
	quit(0 if failures == 0 else 1)
