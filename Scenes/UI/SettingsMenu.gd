extends CanvasLayer
class_name SettingsMenu

## Settings overlay, reachable from the main menu and the pause menu.
##
## Two tabs keep it short instead of one long scroll:
##   AUDIO    - master / music / effects levels
##   GAMEPLAY - battle speed, auto-battle, screen shake, damage numbers, menu FX,
##              fullscreen, vsync, plus a reset.
##
## Audio values live in AudioManager; everything else lives in SettingsManager.
## Both persist to user://settings.cfg, so the Reset button has to write both.

const UIManagerScript = preload("res://UIManager.gd")
const UIResponsiveScript = preload("res://Scripts/UI/UIResponsive.gd")

signal closed()

const TAB_AUDIO: int = 0
const TAB_GAMEPLAY: int = 1
const SPEED_CHOICES: Array[float] = [0.75, 1.0, 1.25, 1.5]

@onready var center_container: Control = get_node_or_null("CenterContainer") as Control
@onready var panel: Control = get_node_or_null("CenterContainer/PanelContainer") as Control
@onready var tab_audio_button: Button = get_node_or_null("CenterContainer/PanelContainer/Margin/Root/Tabs/AudioTab") as Button
@onready var tab_gameplay_button: Button = get_node_or_null("CenterContainer/PanelContainer/Margin/Root/Tabs/GameplayTab") as Button
@onready var audio_page: Control = get_node_or_null("CenterContainer/PanelContainer/Margin/Root/Pages/PageStack/AudioPage") as Control
@onready var gameplay_page: Control = get_node_or_null("CenterContainer/PanelContainer/Margin/Root/Pages/PageStack/GameplayPage") as Control
@onready var back_button: Button = get_node_or_null("CenterContainer/PanelContainer/Margin/Root/Footer/BackButton") as Button
@onready var reset_button: Button = get_node_or_null("CenterContainer/PanelContainer/Margin/Root/Footer/ResetButton") as Button
@onready var close_x: Button = get_node_or_null("CenterContainer/PanelContainer/CloseX") as Button

var _tab: int = TAB_AUDIO
var _building: bool = false

func _ready() -> void:
	name = "SettingsMenu"
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 110
	if center_container:
		center_container.theme = UIManagerScript.create_mobile_theme()
		center_container.mouse_filter = Control.MOUSE_FILTER_STOP
	var dimmer: ColorRect = get_node_or_null("Dimmer") as ColorRect
	if dimmer:
		dimmer.mouse_filter = Control.MOUSE_FILTER_STOP

	_building = true
	_build_audio_page()
	_build_gameplay_page()
	_building = false

	if tab_audio_button:
		tab_audio_button.pressed.connect(func(): _select_tab(TAB_AUDIO))
	if tab_gameplay_button:
		tab_gameplay_button.pressed.connect(func(): _select_tab(TAB_GAMEPLAY))
	if back_button:
		back_button.pressed.connect(_on_back_pressed)
	if reset_button:
		reset_button.pressed.connect(_on_reset_pressed)
	if close_x:
		UIManagerScript.style_close_button(close_x, Vector2(40, 40), "")
		close_x.pressed.connect(_on_back_pressed)

	var relayout_settings: Callable = func() -> void:
		if not panel:
			return
		var fitted: Vector2 = UIResponsiveScript.fit_panel(panel, Vector2(680, 540), 14.0)
		var narrow: bool = fitted.x < 460.0
		var margin_node: MarginContainer = get_node_or_null("CenterContainer/PanelContainer/Margin") as MarginContainer
		if margin_node:
			var pad: int = 12 if narrow else 22
			margin_node.add_theme_constant_override("margin_left", pad)
			margin_node.add_theme_constant_override("margin_right", pad)
		var half_btn: float = clampf((fitted.x - 44.0) * 0.46, 120.0, 170.0)
		if tab_audio_button:
			tab_audio_button.custom_minimum_size = Vector2(minf(150.0, half_btn), 40.0)
		if tab_gameplay_button:
			tab_gameplay_button.custom_minimum_size = Vector2(minf(150.0, half_btn), 40.0)
		if reset_button:
			reset_button.custom_minimum_size = Vector2(half_btn, 44.0 if narrow else 46.0)
		if back_button:
			back_button.custom_minimum_size = Vector2(half_btn, 44.0 if narrow else 46.0)
	relayout_settings.call()
	get_viewport().size_changed.connect(relayout_settings)
	_select_tab(TAB_AUDIO)

# --- pages --------------------------------------------------------------------

func _clear(container: Node) -> void:
	if container == null:
		return
	for child in container.get_children():
		child.queue_free()

func _build_audio_page() -> void:
	if audio_page == null:
		return
	_clear(audio_page)
	var m_val: float = AudioManager.master_volume_linear if AudioManager else 0.85
	var s_val: float = AudioManager.sfx_volume_linear if AudioManager else 0.85

	_add_slider(audio_page, "Master Volume", m_val * 100.0, _on_master_changed)
	_add_slider(audio_page, "Music Volume", _music_percent(m_val), _on_music_changed)
	_add_slider(audio_page, "Effects Volume", s_val * 100.0, _on_sfx_changed)
	_add_toggle(audio_page, "Mute All", AudioManager.is_muted() if AudioManager else false, _on_mute_toggled)

## Music has no saved level of its own yet; expose it against the master level so
## the slider does something meaningful instead of lying.
func _music_percent(master: float) -> float:
	return clampf(master * 100.0, 0.0, 100.0)

func _build_gameplay_page() -> void:
	if gameplay_page == null:
		return
	_clear(gameplay_page)
	var speed: float = SettingsManager.combat_speed if SettingsManager else 1.0
	_add_speed_row(gameplay_page, speed)
	_add_toggle(gameplay_page, "Auto-Battle", SettingsManager.auto_battle if SettingsManager else false, _on_auto_battle_toggled)
	_add_toggle(gameplay_page, "Screen Shake", SettingsManager.screen_shake if SettingsManager else true, _on_shake_toggled)
	_add_toggle(gameplay_page, "Damage Numbers", SettingsManager.show_damage_numbers if SettingsManager else true, _on_damage_numbers_toggled)
	_add_toggle(gameplay_page, "Menu Effects", SettingsManager.menu_fx if SettingsManager else true, _on_menu_fx_toggled)
	_add_toggle(gameplay_page, "Fullscreen", SettingsManager.fullscreen if SettingsManager else false, _on_fullscreen_toggled)
	_add_toggle(gameplay_page, "V-Sync", SettingsManager.vsync if SettingsManager else true, _on_vsync_toggled)

## Row of widgets: [label][control][value]
func _add_row(parent: Node, label_text: String, control: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(115, 0)
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(lbl)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(control)
	parent.add_child(row)
	return row

func _add_slider(parent: Node, label_text: String, value: float, handler: Callable) -> void:
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = value
	slider.custom_minimum_size = Vector2(0, 32)
	var row := _add_row(parent, label_text, slider)
	var val := Label.new()
	val.custom_minimum_size = Vector2(58, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.text = "%d%%" % int(round(value))
	row.add_child(val)
	slider.value_changed.connect(func(v: float):
		val.text = "%d%%" % int(round(v))
		if not _building:
			handler.call(v)
	)

func _add_toggle(parent: Node, label_text: String, value: bool, handler: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(115, 0)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(lbl)

	var check := CheckButton.new()
	check.button_pressed = value
	check.size_flags_horizontal = Control.SIZE_SHRINK_END
	check.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	check.custom_minimum_size = Vector2(0, 40)
	row.add_child(check)
	parent.add_child(row)

	check.toggled.connect(func(on: bool):
		if not _building:
			handler.call(on)
	)

func _add_speed_row(parent: Node, speed: float) -> void:
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 6)
	var group := ButtonGroup.new()
	var index: int = SPEED_CHOICES.find(speed)
	if index < 0:
		index = 1
	for i in range(SPEED_CHOICES.size()):
		var choice: float = SPEED_CHOICES[i]
		var btn := Button.new()
		btn.text = "%sx" % String.num(choice, 2).trim_suffix("0").trim_suffix(".")
		btn.toggle_mode = true
		btn.button_group = group
		btn.button_pressed = (i == index)
		btn.custom_minimum_size = Vector2(46, 36)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var captured: float = choice
		btn.toggled.connect(func(on: bool):
			if on and not _building:
				_on_speed_changed(captured)
		)
		buttons.add_child(btn)
	_add_row(parent, "Battle Speed", buttons)

# --- handlers -----------------------------------------------------------------

func _select_tab(tab: int) -> void:
	_tab = tab
	if audio_page:
		audio_page.visible = tab == TAB_AUDIO
	if gameplay_page:
		gameplay_page.visible = tab == TAB_GAMEPLAY
	if tab_audio_button:
		tab_audio_button.button_pressed = tab == TAB_AUDIO
	if tab_gameplay_button:
		tab_gameplay_button.button_pressed = tab == TAB_GAMEPLAY

func _on_master_changed(val: float) -> void:
	_apply_master(val / 100.0)

func _apply_master(linear: float) -> void:
	if AudioManager:
		AudioManager.set_master_volume_linear(linear, true)
	else:
		AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, linear)))

func _on_music_changed(val: float) -> void:
	# Kept intentionally simple: the music bed rides the master/bgm envelope.
	if AudioManager and AudioManager.bgm_player:
		AudioManager.bgm_player.volume_db = linear_to_db(maxf(0.0001, val / 100.0)) + AudioManager.bgm_volume_db

func _on_sfx_changed(val: float) -> void:
	if AudioManager:
		AudioManager.set_sfx_volume_linear(val / 100.0, true)
	else:
		var bus_idx: int = AudioServer.get_bus_index("SFX")
		if bus_idx >= 0:
			AudioServer.set_bus_volume_db(bus_idx, linear_to_db(maxf(0.0001, val / 100.0)))

func _on_mute_toggled(on: bool) -> void:
	if AudioManager:
		AudioManager.set_muted(on)

func _on_speed_changed(speed: float) -> void:
	if SettingsManager:
		SettingsManager.set_combat_speed(speed)

func _on_auto_battle_toggled(on: bool) -> void:
	if SettingsManager:
		SettingsManager.set_auto_battle(on)

func _on_shake_toggled(on: bool) -> void:
	if SettingsManager:
		SettingsManager.set_screen_shake(on)

func _on_damage_numbers_toggled(on: bool) -> void:
	if SettingsManager:
		SettingsManager.set_show_damage_numbers(on)

func _on_menu_fx_toggled(on: bool) -> void:
	if SettingsManager:
		SettingsManager.set_menu_fx(on)

func _on_fullscreen_toggled(on: bool) -> void:
	if SettingsManager:
		SettingsManager.set_fullscreen(on)

func _on_vsync_toggled(on: bool) -> void:
	if SettingsManager:
		SettingsManager.set_vsync(on)

func _on_reset_pressed() -> void:
	if AudioManager:
		AudioManager.set_master_volume_linear(0.85, true)
		AudioManager.set_sfx_volume_linear(0.85, true)
		AudioManager.set_muted(false)
	if SettingsManager:
		SettingsManager.reset_to_defaults()
	_building = true
	_build_audio_page()
	_build_gameplay_page()
	_building = false
	_select_tab(_tab)

func _on_back_pressed() -> void:
	if AudioManager:
		AudioManager.save_audio_settings()
	if SettingsManager:
		SettingsManager.save_settings()
	closed.emit()
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()
		get_viewport().set_input_as_handled()
