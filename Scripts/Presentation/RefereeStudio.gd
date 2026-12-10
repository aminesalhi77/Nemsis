extends Control
## F6 authoring review only. Does not replace the live arena's old sheet referee.
const RefereeScene = preload("res://Scenes/Characters/Referee.tscn")
var rig: ArenaRefereeRig
var arena_preview: ArenaRefereeRig
var _footer: VBoxContainer
var _readout: Label
var _preview_label: Label
var _scrub: HSlider
var _background: ColorRect
var _native_size: bool = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background = ColorRect.new()
	_background.color = Color("303941")
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_background)
	rig = RefereeScene.instantiate() as ArenaRefereeRig
	rig.name = "Referee"
	add_child(rig)
	rig.set_process(false)
	arena_preview = RefereeScene.instantiate() as ArenaRefereeRig
	arena_preview.name = "ArenaSizePreview"
	add_child(arena_preview)
	arena_preview.set_process(false)
	var header := VBoxContainer.new()
	header.position = Vector2(24, 16)
	add_child(header)
	var title := Label.new()
	title.text = "NEMSIS / SKELETAL REFEREE"
	title.add_theme_font_size_override("font_size", 24)
	header.add_child(title)
	var note := Label.new()
	note.text = "Battle reactions integrated: Shocked / Take_Cover / Celebrate / Enjoying"
	note.add_theme_font_size_override("font_size", 12)
	header.add_child(note)
	_readout = Label.new()
	header.add_child(_readout)
	_preview_label = Label.new()
	_preview_label.text = "110px ARENA-SIZE CHECK\nSame skeleton and motion, synchronized"
	_preview_label.add_theme_font_size_override("font_size", 13)
	add_child(_preview_label)
	_footer = VBoxContainer.new()
	_footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_footer.offset_left = 24
	_footer.offset_right = -24
	_footer.offset_top = -156
	_footer.offset_bottom = -16
	_footer.add_theme_constant_override("separation", 8)
	add_child(_footer)
	var buttons := HFlowContainer.new()
	buttons.add_theme_constant_override("h_separation", 8)
	_footer.add_child(buttons)
	_button(buttons, "PAUSE / RESUME", func() -> void: rig.paused = not rig.paused)
	_button(buttons, "STEP 1/24s", _step)
	_button(buttons, "RESTART IDLE", func() -> void:
		rig.play_idle()
		arena_preview.play_idle()
	)
	_button(buttons, "SHOCKED", func() -> void:
		rig.set_clip("Shocked")
		arena_preview.set_clip("Shocked")
	)
	_button(buttons, "TAKE COVER", func() -> void:
		rig.set_clip("Take_Cover")
		arena_preview.set_clip("Take_Cover")
	)
	_button(buttons, "CELEBRATE", func() -> void:
		rig.set_clip("Celebrate")
		arena_preview.set_clip("Celebrate")
	)
	_button(buttons, "ENJOYING", func() -> void:
		rig.set_clip("Enjoying")
		arena_preview.set_clip("Enjoying")
	)
	_check(buttons, "BIND POSE", func(enabled: bool) -> void:
		rig.show_bind_pose(enabled)
		arena_preview.show_bind_pose(enabled)
	)
	_check(buttons, "BONES / BOOT CONTACTS", func(enabled: bool) -> void:
		rig.set_debug_bones(enabled)
		arena_preview.set_debug_bones(enabled)
	)
	_check(buttons, "110px MAIN VIEW", func(enabled: bool) -> void:
		_native_size = enabled
		_layout()
	)
	_check(buttons, "LIGHT BACKGROUND", func(enabled: bool) -> void:
		_background.color = Color("d7ddd9") if enabled else Color("303941")
	)
	var playback := HBoxContainer.new()
	playback.add_theme_constant_override("separation", 12)
	_footer.add_child(playback)
	var caption := Label.new()
	caption.text = "SPEED"
	playback.add_child(caption)
	var speed_picker := OptionButton.new()
	speed_picker.custom_minimum_size = Vector2(100,44)
	for label in ["0.5x", "1x", "2x"]: speed_picker.add_item(label)
	speed_picker.select(1)
	speed_picker.item_selected.connect(func(index: int) -> void: rig.speed = [0.5,1.0,2.0][index])
	playback.add_child(speed_picker)
	_scrub = HSlider.new()
	_scrub.min_value = 0
	_scrub.max_value = 4
	_scrub.step = 1.0 / 120.0
	_scrub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scrub.custom_minimum_size = Vector2(120,44)
	_scrub.value_changed.connect(func(value: float) -> void:
		rig.paused = true
		rig.seek(value)
		arena_preview.seek(value)
	)
	playback.add_child(_scrub)
	resized.connect(_layout)
	_layout()

func _button(parent: Control, label: String, action: Callable) -> void:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size.y = 44
	button.add_theme_font_size_override("font_size", 12)
	button.pressed.connect(action)
	parent.add_child(button)

func _check(parent: Control, label: String, action: Callable) -> void:
	var check := CheckButton.new()
	check.text = label
	check.custom_minimum_size.y = 44
	check.add_theme_font_size_override("font_size", 12)
	check.toggled.connect(action)
	parent.add_child(check)

func _process(delta: float) -> void:
	if not rig or not arena_preview: return
	rig.advance_pose(delta)
	arena_preview.seek(rig.elapsed)
	_scrub.set_value_no_signal(rig.elapsed)
	_readout.text = "%s  |  %.2f / 4.00s  |  %.1fx%s" % ["BIND" if rig.bind_pose else "WATCH IDLE", rig.elapsed, rig.speed, "  PAUSED" if rig.paused else ""]

func _step() -> void:
	rig.paused = false
	rig.advance_pose(1.0 / 24.0)
	rig.paused = true
	arena_preview.seek(rig.elapsed)

func _layout() -> void:
	if not rig: return
	var view: Vector2 = get_viewport_rect().size
	var height: float = 110.0 if _native_size else maxf(100, minf(view.y - 320, 720))
	var scale_factor: float = minf(height / rig.visible_height, view.x * 0.58 / 640.0)
	rig.scale = Vector2.ONE * scale_factor
	rig.position = Vector2(view.x * (0.43 if view.x >= 900 else 0.5), view.y - 184)
	arena_preview.scale = Vector2.ONE * (110.0 / arena_preview.visible_height)
	arena_preview.position = Vector2(view.x * 0.83, view.y * 0.63)
	arena_preview.visible = view.x >= 900
	_preview_label.visible = arena_preview.visible
	_preview_label.position = Vector2(view.x * 0.72, view.y * 0.63 + 24)
