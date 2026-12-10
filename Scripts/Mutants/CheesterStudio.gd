extends Control
## F6 this scene to review actual runtime bones/AnimationPlayer, not a GIF bake.
@export var visual_key: String = "Cheester"
var actor: CombatSpriteAnimator
var _stage: Node2D
var _readout: Label
var _scrub: HSlider
var _paused: bool = false
var _syncing_slider: bool = false
var _impact_flash: float = 0.0
var _speed: float = 1.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.show_behind_parent = true
	background.color = Color("101a29")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	_stage = Node2D.new()
	add_child(_stage)
	actor = CombatSpriteAnimator.new()
	_stage.add_child(actor)
	var visual: Dictionary = MutantVisuals.definition(visual_key)
	actor.sheet_prefix = str(visual["prefix"])
	actor.configure_rig(str(visual["rig"]), str(visual["motion"]))
	actor.impact_reached.connect(func(_state: String) -> void: _impact_flash = 0.15)
	var header := VBoxContainer.new()
	header.position = Vector2(28, 22)
	add_child(header)
	var eyebrow := Label.new()
	eyebrow.text = "NEMSIS  /  SKELETAL MOTION LAB  /  01"
	eyebrow.add_theme_color_override("font_color", Color("69d8e7"))
	header.add_child(eyebrow)
	var title := Label.new()
	title.text = "CHEESTER" if visual_key == "Cheester" else "CRYSTALLINE SOVEREIGN"
	title.add_theme_font_size_override("font_size", 36)
	header.add_child(title)
	_readout = Label.new()
	header.add_child(_readout)
	var note := Label.new()
	note.text = "Runtime Skeleton2D / AnimationPlayer • %d cut-out parts\nPresentation review only — gene attack buttons are not live combat move choices." % actor.rig.art.size()
	note.add_theme_font_size_override("font_size", 14)
	note.add_theme_color_override("font_color", Color("a9b7c7"))
	header.add_child(note)
	var footer := VBoxContainer.new()
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_left = 28
	footer.offset_right = -28
	footer.offset_top = -186
	footer.offset_bottom = -20
	footer.add_theme_constant_override("separation", 10)
	add_child(footer)
	var actions := HFlowContainer.new()
	footer.add_child(actions)
	for state_name in actor.rig.motions:
		var button := Button.new()
		button.text = state_name.to_upper()
		button.custom_minimum_size = Vector2(100, 42)
		button.pressed.connect(_play.bind(state_name))
		actions.add_child(button)
	var pause := Button.new()
	pause.text = "PAUSE / RESUME"
	pause.custom_minimum_size = Vector2(160, 42)
	pause.pressed.connect(func() -> void: _set_paused(not _paused))
	actions.add_child(pause)
	var step := Button.new()
	step.text = "+1/24 SEC"
	step.custom_minimum_size = Vector2(120, 42)
	step.pressed.connect(func() -> void:
		_set_paused(true)
		actor.rig.advance(1.0 / 24.0)
	)
	actions.add_child(step)
	var toggles := HFlowContainer.new()
	footer.add_child(toggles)
	_check(toggles, "PERSONALITY 4–9s", true, func(value: bool) -> void: actor.rig.auto_flex = value)
	_check(toggles, "BONES", false, func(value: bool) -> void:
		actor.rig.debug_bones = value
		actor.rig.queue_redraw()
	)
	_check(toggles, "FACE LEFT", false, func(value: bool) -> void:
		actor.flip_h = value
		actor.rig.scale.x = -1.0 if value != actor.rig.native_faces_left else 1.0
	)
	_check(toggles, "JOINT OVERLAP", true, _set_overlap)
	var speed_label := Label.new()
	speed_label.text = "  SPEED  "
	toggles.add_child(speed_label)
	var speed := HSlider.new()
	speed.min_value = 0.25
	speed.max_value = 2.0
	speed.step = 0.25
	speed.value = 1.0
	speed.custom_minimum_size = Vector2(140, 30)
	speed.value_changed.connect(func(value: float) -> void:
		_speed = value
		actor.set_animation_speed(10 * value)
	)
	toggles.add_child(speed)
	_scrub = HSlider.new()
	_scrub.min_value = 0.0
	_scrub.max_value = 1.0
	_scrub.step = 0.001
	_scrub.value_changed.connect(func(value: float) -> void:
		if not _syncing_slider:
			_set_paused(true)
			actor.rig.seek_time(value * actor.rig.duration(actor.rig.state))
	)
	footer.add_child(_scrub)
	resized.connect(_layout)
	_layout.call_deferred()

func _layout() -> void:
	_stage.position = Vector2(size.x * 0.5, size.y - 230)
	var fit: float = actor.suggest_display_scale(maxf(80, size.y - 420), maxf(200, size.x - 100))
	actor.scale = Vector2.ONE * fit
	queue_redraw()

func _process(delta: float) -> void:
	_impact_flash = maxf(0, _impact_flash - delta)
	var rig: MutantRig = actor.rig
	var duration: float = rig.duration(rig.state)
	_readout.text = "%s  /  %.2fs : %.2fs  /  %.2f×%s" % [rig.state.to_upper(), fmod(rig.elapsed, duration) if rig.state == "idle" else minf(rig.elapsed, duration), duration, _speed, "  PAUSED" if _paused else ""]
	_syncing_slider = true
	_scrub.value = fmod(rig.elapsed, duration) / duration if rig.state == "idle" else minf(1, rig.elapsed / duration)
	_syncing_slider = false
	queue_redraw()

func _draw() -> void:
	# Ground line is deliberately visible to make foot drift easy to spot.
	if _stage == null:
		return
	var ground: Vector2 = _stage.position
	draw_line(Vector2(30, ground.y + 2), Vector2(size.x - 30, ground.y + 2), Color("4f6c7b"), 1)
	draw_set_transform(ground, 0, Vector2(1, 0.18))
	draw_circle(Vector2.ZERO, actor.get_visual_width() * 0.29, Color(0, 0, 0, 0.22))
	draw_set_transform(Vector2.ZERO)
	if _impact_flash > 0:
		draw_circle(ground + Vector2(actor.get_visual_width() * 0.4 * (-1 if actor.flip_h else 1), -actor.get_visual_height() * 0.55), 22 + 70 * _impact_flash, Color(0.4, 1, 1, _impact_flash * 4), false, 4, true)

func _play(state_name: String) -> void:
	actor.force_revive_for_new_match()
	if state_name.begins_with("attack_"):
		actor.play_attack_presentation(state_name)
	elif state_name != "idle":
		actor.play_animation(state_name)
	_set_paused(false)

func _set_paused(value: bool) -> void:
	_paused = value
	actor.set_process(not value)

func _check(parent: Control, text: String, initial: bool, callback: Callable) -> void:
	var checkbox := CheckButton.new()
	checkbox.text = text
	checkbox.button_pressed = initial
	checkbox.toggled.connect(callback)
	parent.add_child(checkbox)

func _set_overlap(value: bool) -> void:
	for part_name in actor.rig.art:
		var sprite: Sprite2D = actor.rig.art[part_name] as Sprite2D
		sprite.texture = load(str(sprite.get_meta("runtime_path" if value else "source_path"))) as Texture2D
		sprite.offset = sprite.get_meta("runtime_offset" if value else "source_offset")
	actor.rig.refresh_defeat_presentation()
