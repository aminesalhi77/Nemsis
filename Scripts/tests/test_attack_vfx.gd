extends SceneTree
## Effect-packet and real resource/runtime tests. NOT graphical-quality approval.
var failures: int = 0
var assertions: int = 0
var peak_commands: int = 0
var peak_vertices: int = 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	assertions += 1
	if ok: print("PASS: " + message)
	else:
		failures += 1
		push_error("FAIL: " + message)

func _run() -> void:
	var impact_mapping = preload("res://Scripts/Mutants/CombatImpactMapping.gd")
	var expected := {"Pyro": 0, "Aqua": 1, "Terra": 4, "Aether": 5, "Umbra": 6, "Mecha": 7, "Prism": 8}
	for gene: String in expected:
		check(impact_mapping.style_for({"gene": gene}, "Other") == expected[gene], "element impact mapping: " + gene)
	check(impact_mapping.style_for({"vfx_style": "ranged_ice"}, "Other") == 2, "ice requires explicit style")
	check(impact_mapping.style_for({"library_impact": "ice_fracture"}, "Other") == 2, "future ice impact explicit")
	check(impact_mapping.style_for({"library_impact": "lightning_contact"}, "Other") == 3, "future lightning impact explicit")
	check(impact_mapping.style_for({"library_impact": "ice_fracture"}, "RiftBellower") == -1, "rift explicit impact disabled")
	check(impact_mapping.style_for({"vfx_style": "ranged_lightning"}, "Other") == 3, "lightning requires explicit style")
	check(impact_mapping.style_for({"gene": "Umbra"}, "Gravebound") == 9, "grave impact requires Gravebound Umbra")
	check(impact_mapping.style_for({"gene": "Pyro"}, "RiftBellower") == -1, "Rift Bellower retains authored effects")
	check(impact_mapping.style_for({"gene": "unknown"}, "Other") == -1, "unknown gene retains authored effects")
	check(impact_mapping.contact_age({"impact": 12, "fps": 24}, 0.49) < 0.0, "impact clock stays hidden before contact")
	check(is_zero_approx(impact_mapping.contact_age({"impact": 12, "fps": 24}, 0.5)), "impact clock begins at contact")
	check(impact_mapping.contact_age({"impact": 12, "fps": 0}, 1.0) < 0.0, "invalid clock is disabled")
	for name in AttackVFXLayer.TEXTURES:
		var texture: Texture2D = AttackVFXLayer.TEXTURES[name]
		var image: Image = texture.get_image()
		check(image != null and image.get_size() == Vector2i(256,256), "actual imported VFX texture loads: " + str(name))
		check(image.get_pixel(0,0).a == 0 and image.get_pixel(128,128).a > 0, "soft asset has transparent border and nonempty core: " + str(name))
	var slot := Node2D.new()
	var target_slot := Node2D.new()
	root.add_child(slot)
	root.add_child(target_slot)
	slot.position = Vector2(230,520)
	target_slot.position = Vector2(850,520)
	var actor := CombatSpriteAnimator.new()
	var target := CombatSpriteAnimator.new()
	slot.add_child(actor)
	target_slot.add_child(target)
	actor.set_process(false)
	target.set_process(false)
	target.scale = Vector2.ONE * target.suggest_display_scale(165,330)
	var signatures: Array[int] = []
	for identity in ["CrystallineSovereign","Cheester"]:
		var visual: Dictionary = MutantVisuals.definition(identity)
		actor.configure_rig(str(visual["rig"]),str(visual["motion"]))
		actor.rig.auto_flex = false
		actor.scale = Vector2.ONE * actor.suggest_display_scale(180,340)
		var keys: Array = actor.rig.motions.keys()
		for key in keys:
			if not str(key).begins_with("attack_"): continue
			var director := AttackDirector.new()
			root.add_child(director)
			director.start(actor,slot,MoveChoreography.aim_point(actor,target,key),key)
			director.set_process(false)
			var effect: AttackVFX = director.effect
			# User-approved replacement is covered by the separate replacement
			# smoke test; it deliberately has no legacy composer packets.
			if (actor.sheet_prefix == "CrystallineSovereign" and str(key) in ["attack_umbra", "attack_terra", "attack_aether"]) or (actor.sheet_prefix == "Gravebound" and str(key) == "attack_terra") or (actor.sheet_prefix == "AbyssalDiver" and str(key) == "attack_umbra") or (actor.sheet_prefix == "EmberSerpent" and str(key) in ["attack_pyro", "attack_umbra"]) or not preload("res://Scripts/Mutants/CombatVFXReplacements.gd").for_motion(actor.sheet_prefix, str(key)).is_empty():
				director.free()
				continue
			var contact: float = float(director.spec["impact"]) / float(director.spec["fps"])
			var release: float = float(director.spec["release"]) / float(director.spec["fps"])
			var valid: bool = true
			var early_impact: bool = false
			var material_seen: bool = false
			var light_seen: bool = false
			var smoke_seen: bool = false
			for step in range(int(director.duration() * 48) + 1):
				var at: float = float(step) / 48
				director.sample(at)
				peak_commands = maxi(peak_commands,effect.commands.size())
				var vertices: int = 0
				for command in effect.commands:
					if valid and not _valid_command(command):
						print("INVALID VFX ",key," at ",at," ",command)
					valid = valid and _valid_command(command)
					if command.has("points"): vertices += command["points"].size()
					if command["role"] == "impact" and at < contact: early_impact = true
					material_seen = material_seen or command["blend"] == "mix"
					light_seen = light_seen or command["blend"] == "add"
					smoke_seen = smoke_seen or command.get("texture","") == "smoke"
				peak_vertices = maxi(peak_vertices,vertices)
			check(valid,"all effect geometry/colors/sizes finite, normalized and nondegenerate: " + str(key))
			check(not early_impact,"no target impact before approved contact: " + str(key))
			check(light_seen and (material_seen or key == "attack_mecha"),"polished effect uses appropriate material/light batches: " + str(key))
			if director.spec["delivery"] in ["ground_wave","ranged","leap"]:
				check(smoke_seen,"textured vapor/dust supports the delivery: " + str(key))
			director.sample(contact - 0.001)
			var before_contact: bool = true
			for command in effect.commands:
				before_contact = before_contact and command["role"] != "impact"
			check(before_contact,"sub-frame contact boundary remains clean: " + str(key))
			var library_style: int = impact_mapping.style_for(director.spec, actor.sheet_prefix)
			var library_impact: Control = effect.get_node_or_null("LightAndFilaments/LibraryImpact") as Control
			if library_style >= 0:
				check(is_instance_valid(library_impact) and not library_impact.visible, "library impact is hidden before contact: " + str(key))
				director.sample(contact)
				check(is_instance_valid(library_impact) and library_impact.visible and is_zero_approx(float(library_impact.get("elapsed"))), "library impact begins at authored contact: " + str(key))
				if is_instance_valid(library_impact):
					var impact_center: Vector2 = library_impact.position + library_impact.size * Vector2(0.5, 0.53)
					check(impact_center.is_equal_approx(effect.to_local(effect.target_world)), "library impact centered on target: " + str(key))
			director.sample(contact + 0.08)
			var packet: Array[Dictionary] = effect.commands.duplicate(true)
			var signature: int = hash(packet)
			signatures.append(signature)
			var source_pose: Transform2D = (actor.rig.bones["torso"] as Bone2D).global_transform
			var root_position: Vector2 = slot.global_position
			effect.sample(effect.time)
			check(packet == effect.commands and source_pose.is_equal_approx((actor.rig.bones["torso"] as Bone2D).global_transform) and slot.global_position.is_equal_approx(root_position),"effect sampling is pure and stable at zero delta: " + str(key))
			director.sample(release * 0.6)
			director.sample(director.duration())
			director.sample(contact + 0.08)
			check(packet == effect.commands,"backward scrub exactly reconstructs smoke, shards, trails and sparks: " + str(key))
			effect.effects_enabled = false
			effect.sample(effect.time)
			check(not effect.visible and effect.commands.is_empty() and effect.get_child(0).commands.is_empty() and effect.get_child(1).commands.is_empty(),"VFX off clears both light/material batches without moving actor: " + str(key))
			if is_instance_valid(library_impact):
				check(not library_impact.visible, "VFX off hides library impact: " + str(key))
			effect.effects_enabled = true
			effect.sample(contact + 0.08)
			check(packet == effect.commands,"VFX on reconstructs exactly the same presentation: " + str(key))
			check(effect.get_child_count() == 2 and effect.get_child(0).commands.size() + effect.get_child(1).commands.size() == effect.commands.size(),"exactly two pooled render layers, no per-particle nodes: " + str(key))
			var blend: CanvasItemMaterial = effect.get_child(1).material
			check(blend.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD,"only light layer uses additive blending: " + str(key))
			director.finish()
			check(not effect.visible,"completion hides all VFX: " + str(key))
			var reference: WeakRef = weakref(effect)
			director.free()
			check(reference.get_ref() == null,"director cleanup frees effect and pooled layers: " + str(key))
	# Entire timelines are bounded: suitable for an effect pass, not hundreds of
	# scene nodes or an unbounded particle simulation. Print actual worst case.
	check(peak_commands <= 400 and peak_vertices <= 3200,"bounded effect packet budget (<=400 commands / 3200 vertices)")
	check(signatures.size() == 5 and _unique_count(signatures) == 5,"five retained attacks have distinct visual packets, not one recolored impact")
	# Run real studio frames with drawing batches attached for both normal and
	# mirrored direction. This still does not replace graphical review.
	var studio: Node = (load("res://Scenes/Dev/SovereignStudio.tscn") as PackedScene).instantiate()
	root.add_child(studio)
	await process_frame
	studio.call("_play","attack_umbra")
	var preview: AttackDirector = studio.get("director")
	preview.set_process(false)
	preview.sample(1.4)
	await process_frame
	check(preview.effect.visible and preview.effect.commands.size() > 100,"real studio attaches and samples detailed flame batches")
	studio.set("_face_left",true)
	studio.call("_layout")
	studio.call("_play","attack_prism")
	preview = studio.get("director")
	preview.set_process(false)
	preview.sample(1.05)
	await process_frame
	var cross_cut: Control = preview.effect.get_node_or_null("LightAndFilaments/LibraryMelee") as Control
	check(preview.effect.visible and is_instance_valid(cross_cut) and cross_cut.visible and int(cross_cut.get("style")) == 2,"mirrored studio attaches replacement cross-cut")
	studio.queue_free()
	slot.queue_free()
	target_slot.queue_free()
	await process_frame
	print("VFX packet peak: %d commands / %d vertices" % [peak_commands,peak_vertices])
	print("VFX POLISH TESTS: %s (%d assertions, %d failures)" % ["PASS" if failures == 0 else "FAIL",assertions,failures])
	quit(0 if failures == 0 else 1)

func _valid_command(command: Dictionary) -> bool:
	if command["blend"] not in ["add","mix"] or command["role"] not in ["windup","travel","impact"]: return false
	if command["kind"] == "sprite":
		var size: Vector2 = command["size"]
		return AttackVFXLayer.TEXTURES.has(command["texture"]) and (command["position"] as Vector2).is_finite() and size.is_finite() and size.x > 0 and size.y > 0 and is_finite(float(command["angle"])) and _valid_color(command["color"])
	var points: PackedVector2Array = command["points"]
	var colors: PackedColorArray = command["colors"]
	if points.size() < 2 or (colors.size() != 1 and colors.size() != points.size()): return false
	for point in points:
		if not point.is_finite(): return false
	for color in colors:
		if not _valid_color(color): return false
	if command["kind"] == "line": return float(command["width"]) > 0 and is_finite(float(command["width"]))
	return points.size() >= 3 and not Geometry2D.triangulate_polygon(points).is_empty()

func _valid_color(color: Color) -> bool:
	return is_finite(color.r) and is_finite(color.g) and is_finite(color.b) and is_finite(color.a) and color.a >= 0 and color.a <= 1 and minf(color.r,minf(color.g,color.b)) >= 0 and maxf(color.r,maxf(color.g,color.b)) <= 1

func _unique_count(values: Array[int]) -> int:
	var unique: Dictionary = {}
	for value in values: unique[value] = true
	return unique.size()
