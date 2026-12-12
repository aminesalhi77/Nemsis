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
	_check(actor.frames_in_state("defeat") == 48, "shared ash defeat is 48 frames")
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
	# Shared ash effect must be bounded, reversible and sampled from the clip clock.
	actor.force_revive_for_new_match()
	actor.flip_h = false
	actor._process(0)
	var original_color: Color = actor.rig._art_layer.modulate
	actor.play_animation("defeat")
	actor.rig.seek_time(0.1)
	_check(actor.rig._ash_defeat != null and actor.rig.defeat_debris == null, "shared ash replaces colored debris")
	actor.rig.seek_time(1.1)
	var first_color: Color = actor.rig._art_layer.modulate
	var first_ash: Array = actor.rig._ash_defeat._specks.duplicate(true)
	_check(first_color.a < 0.01 and first_ash.size() == 96, "body fades into bounded ash")
	actor.rig.seek_time(0.1)
	_check(actor.rig._art_layer.modulate.a > 0.99, "backward scrub restores body opacity")
	actor.rig.seek_time(1.1)
	_check(actor.rig._art_layer.modulate == first_color and actor.rig._ash_defeat._specks == first_ash, "scrub reconstructs identical ash data")
	actor.force_revive_for_new_match()
	_check(actor.rig._ash_defeat == null and actor.rig._art_layer.modulate == original_color, "revive frees ash and restores visual tint")
	var only_on_defeat: bool = true
	for state_name in ["idle", "attack", "hurt", "flex"]:
		actor.play_animation(state_name)
		actor._process(0.1)
		only_on_defeat = only_on_defeat and actor.rig._ash_defeat == null
	_check(only_on_defeat, "living states never create ash")
	var controller: Node = (load("res://Scripts/Managers/CombatVisualController.gd") as Script).new()
	root.add_child(controller)
	var sprite_map: Dictionary = controller.get("_sprite_map")
	sprite_map["test_fighter"] = actor
	actor.force_revive_for_new_match()
	actor.play_animation("defeat")
	_observe_result_barrier(controller)
	actor._process(0.7)
	await process_frame
	_check(not _result_wait_done, "result presentation barrier waits during ash animation")
	actor._process(2.0)
	await process_frame
	_check(_result_wait_done, "result presentation barrier releases after shared ash animation")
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

func _observe_result_barrier(controller: Node) -> void:
	await controller.call("wait_for_defeat_presentations")
	_result_wait_done = true
