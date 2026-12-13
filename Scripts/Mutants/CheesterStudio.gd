extends Control
## F6: the exact same AttackDirector/body/travel/VFX used in battle.
@export var visual_key: String = "Cheester"
var actor: CombatSpriteAnimator
var opponent: CombatSpriteAnimator
var director: AttackDirector
var _source_slot: Node2D
var _target_slot: Node2D
var _readout: Label
var _scrub: HSlider
var _paused: bool = false
var _syncing_slider: bool = false
var _speed: float = 1.0
var _vfx: bool = true
var _face_left: bool = false
var _footer: VBoxContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color("101725")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	_source_slot = Node2D.new()
	_target_slot = Node2D.new()
	add_child(_source_slot)
	add_child(_target_slot)
	actor = CombatSpriteAnimator.new()
	opponent = CombatSpriteAnimator.new()
	_source_slot.add_child(actor)
	_target_slot.add_child(opponent)
	_configure(actor, visual_key)
	_configure(opponent, "Cheester" if visual_key == "CrystallineSovereign" else "CrystallineSovereign")
	actor.rig.auto_flex = false
	opponent.rig.auto_flex = false
	var header := VBoxContainer.new()
	header.position = Vector2(28, 18)
	add_child(header)
	var eyebrow := Label.new()
	eyebrow.text = "NEMSIS  /  ATTACK CHOREOGRAPHY LAB"
	eyebrow.add_theme_color_override("font_color", Color("76dcf2"))
	header.add_child(eyebrow)
	var title := Label.new()
	title.text = {"Cheester": "CHEESTER", "CrystallineSovereign": "CRYSTALLINE SOVEREIGN", "Pyro": "PYRO", "Aqua": "AQUA", "Terra": "TERRA", "Aether": "AETHER", "Umbra": "UMBRA", "Mecha": "MECHA", "Prism": "PRISM", "Gravebound": "GRAVEBOUND", "AbyssalDiver": "ABYSSAL DIVER", "SkeletonKing": "SKELETON KING", "DreadCavalier": "DREAD CAVALIER", "EmberSerpent": "EMBER SERPENT", "CrowReactor": "CROW REACTOR — MOTION STUDY"}.get(visual_key, visual_key.to_upper())
	title.add_theme_font_size_override("font_size", 30)
	header.add_child(title)
	_readout = Label.new()
	header.add_child(_readout)
	var note := Label.new()
	note.text = "Idle, two personality flexes, hurt, three attacks and Reactor Meltdown share one clock." if visual_key == "CrowReactor" else "Body + delivery + contact + VFX share one clock. The opponent is a rehearsal target.\nDisable VFX to inspect weight and follow-through. No damage is dealt in this lab."
	note.add_theme_font_size_override("font_size", 14)
	note.add_theme_color_override("font_color", Color("9baec6"))
	header.add_child(note)
	_footer = VBoxContainer.new()
	_footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_footer.offset_left = 24
	_footer.offset_right = -24
	_footer.offset_top = -186
	_footer.offset_bottom = -16
	_footer.add_theme_constant_override("separation", 8)
	add_child(_footer)
	var actions := HFlowContainer.new()
	_footer.add_child(actions)
	for key in actor.rig.motions:
		if not str(key).begins_with("attack_"):
			continue
		var spec: Dictionary = actor.rig.motions[key]
		_button(actions, str(spec["gene"]).to_upper() + "  /  " + str(spec["label"]), _play.bind(str(key)))
	var controls := HFlowContainer.new()
	_footer.add_child(controls)
	for state in ["idle", "hurt", "defeat", "flex"]:
		if actor.rig.motions.has(state):
			_button(controls, "PERSONALITY" if state == "flex" else state.to_upper(), _play.bind(state))
	if actor.rig.motions.has("roar"):
		_button(controls, "ROAR", _play.bind("roar"))
	_button(controls, "PAUSE / RESUME", func() -> void: _set_paused(not _paused))
	_button(controls, "+1/24 SEC", _step)
	var toggles := HFlowContainer.new()
	_footer.add_child(toggles)
	if visual_key != "CrowReactor" or actor.rig.motions.has("attack_mecha"):
		_check(toggles, "ATTACK VFX" if visual_key == "CrowReactor" else "VFX", true, func(value: bool) -> void:
			_vfx = value
			if is_instance_valid(director):
				director.effect.effects_enabled = value
				director.sample(director.elapsed)
		)
	_check(toggles, "BONES", false, func(value: bool) -> void:
		actor.rig.debug_bones = value
		actor.rig.queue_redraw()
	)
	_check(toggles, "FACE LEFT", false, func(value: bool) -> void:
		_face_left = value
		_layout()
	)
	if actor.rig.motions.has("flex"):
		_check(toggles, "PERSONALITY 4–9s", false, func(value: bool) -> void: actor.rig.auto_flex = value)
	var speed := HSlider.new()
	speed.min_value = 0.25
	speed.max_value = 2
	speed.step = 0.25
	speed.value = 1
	speed.custom_minimum_size = Vector2(140, 32)
	speed.value_changed.connect(func(value: float) -> void:
		_speed = value
		actor.set_animation_speed(value * 10)
	)
	toggles.add_child(speed)
	_scrub = HSlider.new()
	_scrub.min_value = 0
	_scrub.max_value = 1
	_scrub.step = 0.001
	_scrub.value_changed.connect(func(value: float) -> void:
		if _syncing_slider:
			return
		_set_paused(true)
		if is_instance_valid(director):
			director.sample(value * director.duration())
		else:
			actor.rig.seek_time(value * actor.rig.duration(actor.rig.state))
	)
	_footer.add_child(_scrub)
	resized.connect(_layout)
	_layout.call_deferred()

func _configure(sprite: CombatSpriteAnimator, key: String) -> void:
	var entry: Dictionary = MutantVisuals.definition(key)
	sprite.configure_rig(str(entry["rig"]), str(entry["motion"]))

func _layout() -> void:
	_clear_director()
	var floor_y: float = size.y - 218
	_source_slot.position = Vector2(size.x * (0.72 if _face_left else 0.28), floor_y)
	_target_slot.position = Vector2(size.x * (0.28 if _face_left else 0.72), floor_y)
	var target_height: float = minf(280, maxf(80, (floor_y - 150) * 0.46))
	actor.scale = Vector2.ONE * actor.suggest_display_scale(target_height, size.x * 0.36)
	opponent.scale = Vector2.ONE * opponent.suggest_display_scale(target_height * 0.9, size.x * 0.32)
	actor.flip_h = _face_left
	opponent.flip_h = not _face_left
	actor._process(0)
	opponent._process(0)
	queue_redraw()

func _process(_delta: float) -> void:
	if not is_instance_valid(actor) or _scrub == null:
		return
	var elapsed: float = director.elapsed if is_instance_valid(director) else actor.rig.elapsed
	var duration: float = director.duration() if is_instance_valid(director) else actor.rig.duration(actor.rig.state)
	var key: String = director.motion if is_instance_valid(director) else (actor.rig.personality_motion if actor.rig.state == "flex" else actor.rig.state)
	_readout.text = "%s  /  %.2f : %.2fs  /  %.2f×  /  %s" % [key.to_upper(), minf(elapsed, duration), duration, _speed, "PAUSED" if _paused else "PLAYING"]
	_syncing_slider = true
	_scrub.value = clampf(elapsed / duration, 0, 1) if key != "idle" else fmod(elapsed, duration) / duration
	_syncing_slider = false
	if is_instance_valid(director):
		var hit_age: float = elapsed - float(director.spec["impact"]) / float(director.spec["fps"])
		if hit_age >= 0 and hit_age <= opponent.rig.duration("hurt"):
			if opponent.rig.state != "hurt":
				opponent.rig.play("hurt", true, 0)
			opponent.rig.seek_time(hit_age)
		elif opponent.rig.state != "idle":
			opponent.rig.play("idle", true, 0)
	queue_redraw()

func _draw() -> void:
	if _source_slot == null:
		return
	var floor_y: float = _source_slot.position.y
	draw_line(Vector2(20, floor_y + 1), Vector2(size.x - 20, floor_y + 1), Color("40566c"), 1)
	for slot in [_source_slot, _target_slot]:
		draw_set_transform(slot.position, 0, Vector2(1, 0.16))
		draw_circle(Vector2.ZERO, 80, Color(0, 0, 0, 0.28))
	draw_set_transform(Vector2.ZERO)

func _play(key: String) -> void:
	_clear_director()
	actor.force_revive_for_new_match()
	opponent.force_revive_for_new_match()
	opponent.set_process(false)
	if key.begins_with("attack_"):
		director = AttackDirector.new()
		add_child(director)
		var spec: Dictionary = actor.rig.motions[key]
		director.start(actor, _source_slot, MoveChoreography.aim_point(actor, opponent, key), key)
		director.effect.effects_enabled = _vfx
		director.sample(director.elapsed)
	elif key == "roar" and actor.rig.motions.has("roar"):
		actor.rig.play("roar", true)
	elif key != "idle":
		actor.play_animation(key)
	_set_paused(false)

func _clear_director() -> void:
	if is_instance_valid(director):
		director.finish()
		director.free()
	director = null

func _set_paused(value: bool) -> void:
	_paused = value
	if is_instance_valid(director):
		director.running = not value
		if not value:
			if director.elapsed >= director.duration():
				director.sample(0)
			director.done = false
			director.contact_sent = director.elapsed >= float(director.spec["impact"]) / float(director.spec["fps"])
		actor.set_process(false)
	else:
		actor.set_process(not value)

func _step() -> void:
	_set_paused(true)
	if is_instance_valid(director):
		director.sample(director.elapsed + 1.0 / 24.0)
	else:
		actor.rig.seek_time(actor.rig.elapsed + 1.0 / 24.0)

func _button(parent: Control, text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(92, 38)
	button.pressed.connect(callback)
	parent.add_child(button)

func _check(parent: Control, text: String, initial: bool, callback: Callable) -> void:
	var checkbox := CheckButton.new()
	checkbox.text = text
	checkbox.button_pressed = initial
	checkbox.toggled.connect(callback)
	parent.add_child(checkbox)
