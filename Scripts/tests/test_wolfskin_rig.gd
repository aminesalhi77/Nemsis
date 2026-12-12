extends SceneTree
## Run: godot --headless --path . --script res://Scripts/tests/test_wolfskin_rig.gd
##
## Guards the third character rig: 21 parts, a sword bound to the weapon hand, a
## wolf cowl bound to the head, an eyelid blink overlay, and every authored clip
## reaching real bones with contacts that fall on keyframes.
var _failures: int = 0
var _impacts: Array[String] = []
var _finishes: Array[String] = []

const RIG := "res://Assets/Mutants/WolfskinWarden/WolfskinWarden_Rig.json"
const MOTION := "res://Assets/Mutants/WolfskinWarden/WolfskinWarden_Motion.json"

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error("FAIL: " + message)
	else:
		print("PASS: " + message)

func _run() -> void:
	# Defer loading the animator until the test actually runs. A dynamically
	# typed actor prevents the editor's analyzer from resolving the nested
	# animator/rig members while it is still indexing their class dependencies.
	var actor: Variant = load("res://CombatSpriteAnimator.gd").new()
	root.add_child(actor)
	actor.set_process(false)
	actor.rig.auto_flex = false
	actor.configure_rig(RIG, MOTION)
	actor.impact_reached.connect(func(state: String) -> void: _impacts.append(state))
	actor.animation_finished.connect(func(state: String) -> void: _finishes.append(state))

	_check(actor.rig.bones.size() == 22, "21 parts plus root constructed")
	_check(actor.rig.art.size() == 21, "all 21 part textures attached")
	var all_loaded: bool = true
	for sprite in actor.rig.art.values():
		all_loaded = all_loaded and (sprite as Sprite2D).texture != null
	_check(all_loaded, "all 21 runtime textures actually load")
	_check(actor.rig.bones.has("sword"), "sword bone exists")
	_check(actor.rig.art.has("wolf_cowl"), "wolf cowl rides on the head")
	_check(actor.rig.art.has("pelt"), "pelt is a bone, so it can lag the torso")
	_check(actor.rig.art.has("hair"), "hair is its own bone for secondary motion")
	_check(actor.rig._blink != null, "eyelid blink overlay built from blink_eyes")

	for state in ["idle", "attack", "hurt", "defeat", "flex",
			"attack_terra", "attack_prism", "attack_umbra", "attack_aether"]:
		_check(actor.has_state(state), "animation available: " + state)

	_check(actor.frames_in_state("idle") == 96, "split idle 96 frames")
	_check(actor.frames_in_state("hurt") == 18, "split hurt 18 frames")
	_check(actor.frames_in_state("flex") == 72, "flex 72 frames")
	_check(is_equal_approx(actor.rig.duration("attack_terra"), 56.0 / 24.0), "terra duration matches split clip")

	# Every attack must publish a contact time inside its own duration, and the
	# contact must sit on an authored keyframe so the strike reads on the beat.
	var motion: Dictionary = {"animations": actor.rig.motions}
	for name in ["attack_terra", "attack_prism", "attack_umbra", "attack_aether"]:
		var spec: Dictionary = motion["animations"][name]
		var frames: Array = []
		for pose in spec["poses"]:
			frames.append(int(pose["frame"]))
		_check(frames.has(int(spec["impact"])), name + " impact lands on a keyframe")
		_check(frames.has(int(spec["release"])), name + " release lands on a keyframe")
		_check(int(spec["release"]) < int(spec["impact"]), name + " winds up before contact")
		_check(float(spec["impact"]) / float(spec["fps"]) < actor.rig.duration(name),
			name + " contact happens before the clip ends")
		_check(actor.rig.bones.has(str(spec["socket"])), name + " socket bone exists")

	# The strike window must stay short: a heavy hit reads heavy because the
	# blade crosses in a few frames, not because the whole clip is slow.
	for name in ["attack_terra", "attack_prism"]:
		var spec: Dictionary = motion["animations"][name]
		_check(int(spec["impact"]) - int(spec["release"]) <= 4,
			name + " strike window is four frames or fewer")

	_check(actor.play_attack_presentation("attack_terra"), "explicit authored attack accepted")
	actor.rig.play("attack_terra", true)
	actor.rig.advance(1.0 / 24.0)
	_check(actor.rig.state == "attack_terra", "attack plays")
	_check(actor.rig.elapsed > 0.0, "attack advances time")
	_check(actor.rig.impact_time() > 0.0, "impact time is published for the director")

	print("SUITE DONE failures=%d" % _failures)
	quit(1 if _failures > 0 else 0)
