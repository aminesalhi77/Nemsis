extends SceneTree
## Run: godot --headless --path . --script res://Scripts/tests/test_cheester_rig.gd
var _failures: int = 0
var _impacts: Array[String] = []
var _finishes: Array[String] = []
var _impact_wait_done: bool = false
var _state_wait_done: bool = false
var _result_wait_done: bool = false

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error("FAIL: " + message)
	else:
		print("PASS: " + message)

func _run() -> void:
	var actor := CombatSpriteAnimator.new()
	root.add_child(actor)
	actor.set_process(false)
	actor.rig.auto_flex = false
	actor.impact_reached.connect(func(state: String) -> void: _impacts.append(state))
	actor.animation_finished.connect(func(state: String) -> void: _finishes.append(state))
	_check(actor.rig.bones.size() == 19, "18 bones plus root constructed from non-parent-first JSON")
	_check(actor.rig.art.size() == 18, "all 18 part textures attached")
	for clip in ["idle", "flex", "hurt", "attack_mecha", "attack_terra"]:
		_check(actor.rig.motions.has(clip) and actor.rig.player.has_animation(clip), "split animation loads: " + clip)
	_check(actor.rig.motions.has("hurt") and actor.rig.motions.has("defeat"), "hurt and inline defeat still load")
	var all_loaded: bool = true
	for sprite in actor.rig.art.values():
		all_loaded = all_loaded and (sprite as Sprite2D).texture != null
	_check(all_loaded, "all 18 runtime textures actually load")
	_check(actor.texture == null, "no hidden sprite-sheet renderer")
	for state in ["idle", "attack", "hurt", "defeat", "flex"]:
		_check(actor.has_state(state), "animation available: " + state)
	_check(actor.frames_in_state("idle") == 72, "idle 72 frames")
	_check(actor.frames_in_state("attack") == 36, "heavy attack 36 frames")
	_check(actor.frames_in_state("hurt") == 18, "hurt 18 frames")
	_check(actor.frames_in_state("defeat") == 60, "defeat 60 frames with breakup")
	actor.rig.seek_time(0.0)
	var boot: Bone2D = actor.rig.bones["boot_l"]
	var boot_rest: Transform2D = boot.global_transform
	var torso: Bone2D = actor.rig.bones["torso"]
	var torso_rest: Transform2D = torso.global_transform
	actor.rig.seek_time(1.5)
	_check(boot.global_transform.is_equal_approx(boot_rest), "idle keeps boots planted")
	_check(not torso.global_transform.is_equal_approx(torso_rest), "idle actually animates chest bones")
	actor.rig.seek_time(6.0)
	_check(torso.global_transform.is_equal_approx(torso_rest), "idle endpoint returns to bind pose")
	actor.force_revive_for_new_match()
	actor.rig.advance(0.5)
	_check(actor.rig._cheester_idle_aura != null and actor.rig._cheester_idle_aura.visible, "idle reactor effect appears")
	actor.play_animation("attack")
	_check(not actor.rig._cheester_idle_aura.visible, "idle reactor effect stops on attack")
	actor._process(16.0 / 24.0)
	_check(_impacts.is_empty(), "no premature contact")
	actor._process(1.01 / 24.0)
	_check(_impacts == ["attack"], "one impact on authored frame 17")
	actor._process(20.0 / 24.0)
	_check(_impacts.size() == 1, "no duplicated impact on large delta")
	_check(_finishes.count("attack") == 1 and actor.current_state == "idle", "attack finishes once and recovers")
	actor.play_animation("flex")
	actor.rig.seek_time(1.25)
	_check(actor.rig._cheester_flex_effects.size() == 2 and actor.rig._cheester_flex_effects[0].visible and actor.rig._cheester_flex_effects[1].visible, "personality effect follows core and gauntlet")
	actor.play_animation("hurt")
	_check(actor.rig._cheester_hurt_reactor != null and actor.rig._cheester_hurt_reactor.visible, "hurt reactor flicker starts at impact")
	_check(not actor.rig._cheester_flex_effects[0].visible and not actor.rig._cheester_flex_effects[1].visible, "interrupted personality effect clears immediately")
	actor._process(0.76)
	_check(_finishes.count("flex") == 0, "combat interrupts flex with no delayed completion")
	_check(_finishes.count("hurt") == 1 and actor.current_state == "idle", "hurt recovers to idle")
	_check(not actor.rig._cheester_hurt_reactor.visible, "hurt reactor flicker clears after recovery")
	actor.play_animation("defeat")
	actor._process(actor.rig.duration("defeat") + 0.05)
	var held: Transform2D = (actor.rig.bones["root"] as Bone2D).transform
	actor.play_animation("idle")
	actor._process(12.0)
	_check(actor.current_state == "die" and actor.rig.finished, "defeat holds and rejects further actions")
	_check((actor.rig.bones["root"] as Bone2D).transform.is_equal_approx(held), "corpse does not flex or drift")
	_check(_finishes.count("die") == 1, "defeat completes exactly once")
	actor.force_revive_for_new_match()
	_check(actor.current_state == "idle" and not actor.rig.finished, "fresh match revives cleanly")
	actor.set_animation_speed(20.0)
	_check(is_equal_approx(actor.get_impact_time(), 8.5 / 24.0), "2x speed scales impact timing")
	actor.play_animation("attack")
	actor._process(8.51 / 24.0)
	_check(_impacts.size() == 2, "2x animation clock reaches same contact pose")
	actor.set_animation_speed(10)
	actor.force_revive_for_new_match()
	actor.rig.auto_flex = true
	actor.rig._idle_remaining = 4.0
	actor._process(3.99)
	_check(actor.current_state == "idle", "random flex never starts before idle countdown")
	actor.play_animation("idle")
	actor._process(0.02)
	_check(actor.current_state == "flex", "repeated idle calls do not reset flex countdown")
	actor.play_animation("attack")
	_check(actor.current_state == "attack" and actor.rig.state == "attack", "attack immediately interrupts automatic flex")
	actor.flip_h = true
	actor._process(0)
	_check(actor.rig.scale.x == -1, "facing mirrors whole skeleton")
	_check(actor.suggest_display_scale(124, 178) < 0.1, "HD rig scales to arena bounds without legacy clamp")
	var portrait: AtlasTexture = MutantRig.portrait()
	_check(portrait.atlas != null and portrait.region.size.x == 740, "portrait uses full master crop, not 4x2 cell")
	var scene: PackedScene = load("res://player_sprite.tscn") as PackedScene
	_check(scene != null, "legacy scene retains valid resource and node identity")
	actor.force_revive_for_new_match()
	actor.rig.auto_flex = false
	actor.play_animation("attack")
	_observe_impact(actor)
	_observe_end(actor, "attack")
	actor._process(17.01 / 24.0)
	await process_frame
	_check(_impact_wait_done and not _state_wait_done, "awaitable impact resumes before attack completion")
	actor._process(1.0)
	await process_frame
	_check(_state_wait_done, "awaitable state end resumes after recovery")
	_state_wait_done = false
	actor.play_animation("flex")
	_observe_end(actor, "flex")
	actor.play_animation("hurt")
	await process_frame
	_check(_state_wait_done, "awaitable flex end resumes immediately on interruption")
	# Defeat-only revision: separation is explicit, deterministic and reversible.
	actor.force_revive_for_new_match()
	actor.flip_h = false
	actor._process(0)
	var planted_left: Transform2D = (actor.rig.bones["boot_l"] as Bone2D).global_transform
	var planted_right: Transform2D = (actor.rig.bones["boot_r"] as Bone2D).global_transform
	actor.play_animation("defeat")
	actor._process(0.25)
	_check(actor.rig.defeat_debris == null and (actor.rig.art["torso"] as Sprite2D).is_visible_in_tree(), "pain beat keeps the full body connected")
	var feet_planted: bool = true
	for key_frame in [0, 3, 7, 12, 19, 25, 30]:
		actor.rig.seek_time(float(key_frame) / 24.0)
		feet_planted = feet_planted and (actor.rig.bones["boot_l"] as Bone2D).global_transform.is_equal_approx(planted_left)
		feet_planted = feet_planted and (actor.rig.bones["boot_r"] as Bone2D).global_transform.is_equal_approx(planted_right)
	_check(feet_planted, "pain/buckle keys keep both boots planted until fracture")
	actor.rig.seek_time(29.0 / 24.0)
	_check(actor.rig.defeat_debris == null, "no parts detach before authored fracture frame 30")
	actor.rig.seek_time(30.0 / 24.0)
	_check(actor.rig.defeat_debris != null and actor.rig.defeat_debris.fragments.size() == 18, "fracture releases all 18 real art pieces exactly on frame 30")
	_check(not (actor.rig.art["torso"] as Sprite2D).is_visible_in_tree(), "intact body is hidden, not duplicated under debris")
	var seamless: bool = true
	for fragment in actor.rig.defeat_debris.fragments:
		var piece: Sprite2D = fragment["sprite"] as Sprite2D
		var part_name: String = str(piece.name).trim_prefix("Debris_")
		var original: Sprite2D = actor.rig.art[part_name] as Sprite2D
		var new_corner: Vector2 = piece.transform * (-piece.texture.get_size() * 0.5)
		var old_corner: Vector2 = original.transform * original.offset
		seamless = seamless and new_corner.is_equal_approx(old_corner)
	_check(seamless, "detachment preserves original part transforms with no one-frame position jump")
	actor.rig.seek_time(1.65)
	var first_sample: Array[Transform2D] = _fragment_transforms(actor)
	actor.rig.seek_time(2.2)
	actor.rig.seek_time(1.65)
	_check(_same_transforms(first_sample, _fragment_transforms(actor)), "scrubbing samples deterministic breakup positions")
	actor.rig.seek_time(0.4)
	_check(actor.rig.defeat_debris == null and (actor.rig.art["torso"] as Sprite2D).is_visible_in_tree(), "scrubbing before fracture restores connected body")
	actor.rig.seek_time(1.65)
	_check(_same_transforms(first_sample, _fragment_transforms(actor)), "rebuilding debris from a backward scrub gives the identical pose")
	actor.force_revive_for_new_match()
	actor.play_animation("defeat")
	for i in range(61):
		actor._process(1.0 / 24.0)
	var fine_steps: Array[Transform2D] = _fragment_transforms(actor)
	var above_floor: bool = true
	for fragment in actor.rig.defeat_debris.fragments:
		var piece: Sprite2D = fragment["sprite"] as Sprite2D
		var half: Vector2 = piece.texture.get_size() * 0.5
		for corner in [Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y), Vector2(-half.x, half.y)]:
			above_floor = above_floor and (piece.transform * corner).y <= 0.01
	_check(above_floor, "all settled fragment corners remain above the ground line")
	actor._process(10)
	_check(_same_transforms(fine_steps, _fragment_transforms(actor)), "settled remains hold without drift or re-explosion")
	actor.force_revive_for_new_match()
	actor.play_animation("defeat")
	actor._process(3.0)
	_check(_same_transforms(fine_steps, _fragment_transforms(actor)), "large delta and fine stepping produce identical final debris")
	actor.force_revive_for_new_match()
	actor._process(0)
	_check(actor.rig.defeat_debris == null and not actor.rig.has_node("DefeatDebris"), "reset frees all debris and its child pieces")
	_check((actor.rig.art["torso"] as Sprite2D).is_visible_in_tree(), "reset restores intact Cheester")
	var only_on_defeat: bool = true
	for state_name in ["idle", "attack", "hurt", "flex"]:
		actor.play_animation(state_name)
		actor._process(0.1)
		only_on_defeat = only_on_defeat and actor.rig.defeat_debris == null and (actor.rig.art["torso"] as Sprite2D).is_visible_in_tree()
	_check(only_on_defeat, "idle/attack/hurt/flex never detach body parts")
	var controller: Node = (load("res://Scripts/Managers/CombatVisualController.gd") as Script).new()
	root.add_child(controller)
	var sprite_map: Dictionary = controller.get("_sprite_map")
	sprite_map["test_fighter"] = actor
	actor.force_revive_for_new_match()
	actor.play_animation("defeat")
	_observe_result_barrier(controller)
	actor._process(0.7)
	await process_frame
	_check(not _result_wait_done, "result presentation barrier waits through the pain beat")
	actor._process(2.0)
	await process_frame
	_check(_result_wait_done, "result presentation barrier releases after pieces settle")
	controller.queue_free()
	actor.queue_free()
	await process_frame
	print("CHEESTER TESTS: ", "PASS" if _failures == 0 else "FAIL", " (", _failures, " failures)")
	quit(0 if _failures == 0 else 1)

func _observe_impact(actor: CombatSpriteAnimator) -> void:
	await actor.wait_for_impact()
	_impact_wait_done = true

func _observe_end(actor: CombatSpriteAnimator, state_name: String) -> void:
	await actor.wait_for_state_end(state_name)
	_state_wait_done = true

func _fragment_transforms(actor: CombatSpriteAnimator) -> Array[Transform2D]:
	var result: Array[Transform2D] = []
	for fragment in actor.rig.defeat_debris.fragments:
		result.append((fragment["sprite"] as Sprite2D).transform)
	return result

func _same_transforms(first: Array[Transform2D], second: Array[Transform2D]) -> bool:
	if first.size() != second.size():
		return false
	for i in range(first.size()):
		if not first[i].is_equal_approx(second[i]):
			return false
	return true

func _observe_result_barrier(controller: Node) -> void:
	await controller.call("wait_for_defeat_presentations")
	_result_wait_done = true
