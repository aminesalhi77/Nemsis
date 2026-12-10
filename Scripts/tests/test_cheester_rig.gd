extends SceneTree
## Run: godot --headless --path . --script res://Scripts/tests/test_cheester_rig.gd
var _failures: int = 0
var _impacts: Array[String] = []
var _finishes: Array[String] = []
var _impact_wait_done: bool = false
var _state_wait_done: bool = false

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
	var all_loaded: bool = true
	for sprite in actor.rig.art.values():
		all_loaded = all_loaded and (sprite as Sprite2D).texture != null
	_check(all_loaded, "all 18 runtime textures actually load")
	_check(actor.texture == null, "no hidden sprite-sheet renderer")
	for state in ["idle", "attack", "hurt", "defeat", "flex"]:
		_check(actor.has_state(state), "animation available: " + state)
	_check(actor.frames_in_state("idle") == 36, "idle 36 frames")
	_check(actor.frames_in_state("attack") == 16, "attack 16 frames")
	_check(actor.frames_in_state("hurt") == 10, "hurt 10 frames")
	_check(actor.frames_in_state("defeat") == 26, "defeat 26 frames")
	actor.rig.seek_time(0.0)
	var boot: Bone2D = actor.rig.bones["boot_l"]
	var boot_rest: Transform2D = boot.global_transform
	var torso: Bone2D = actor.rig.bones["torso"]
	var torso_rest: Transform2D = torso.global_transform
	actor.rig.seek_time(1.5)
	_check(boot.global_transform.is_equal_approx(boot_rest), "idle keeps boots planted")
	_check(not torso.global_transform.is_equal_approx(torso_rest), "idle actually animates chest bones")
	actor.rig.seek_time(3.0)
	_check(torso.global_transform.is_equal_approx(torso_rest), "idle endpoint returns to bind pose")
	actor.force_revive_for_new_match()
	actor.play_animation("attack")
	actor._process(7.0 / 24.0)
	_check(_impacts.is_empty(), "no premature contact")
	actor._process(1.01 / 24.0)
	_check(_impacts == ["attack"], "one impact on authored frame 8")
	actor._process(20.0 / 24.0)
	_check(_impacts.size() == 1, "no duplicated impact on large delta")
	_check(_finishes.count("attack") == 1 and actor.current_state == "idle", "attack finishes once and recovers")
	actor.play_animation("flex")
	actor._process(0.25)
	actor.play_animation("hurt")
	actor._process(0.5)
	_check(_finishes.count("flex") == 0, "combat interrupts flex with no delayed completion")
	_check(_finishes.count("hurt") == 1 and actor.current_state == "idle", "hurt recovers to idle")
	actor.play_animation("defeat")
	actor._process(2.0)
	var held: Transform2D = (actor.rig.bones["root"] as Bone2D).transform
	actor.play_animation("idle")
	actor._process(12.0)
	_check(actor.current_state == "die" and actor.rig.finished, "defeat holds and rejects further actions")
	_check((actor.rig.bones["root"] as Bone2D).transform.is_equal_approx(held), "corpse does not flex or drift")
	_check(_finishes.count("die") == 1, "defeat completes exactly once")
	actor.force_revive_for_new_match()
	_check(actor.current_state == "idle" and not actor.rig.finished, "fresh match revives cleanly")
	actor.set_animation_speed(20.0)
	_check(is_equal_approx(actor.get_impact_time(), 4.0 / 24.0), "2x speed scales impact timing")
	actor.play_animation("attack")
	actor._process(4.01 / 24.0)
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
	actor._process(8.01 / 24.0)
	await process_frame
	_check(_impact_wait_done and not _state_wait_done, "awaitable impact resumes before attack completion")
	actor._process(0.5)
	await process_frame
	_check(_state_wait_done, "awaitable state end resumes after recovery")
	_state_wait_done = false
	actor.play_animation("flex")
	_observe_end(actor, "flex")
	actor.play_animation("hurt")
	await process_frame
	_check(_state_wait_done, "awaitable flex end resumes immediately on interruption")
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
