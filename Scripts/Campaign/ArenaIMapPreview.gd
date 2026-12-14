extends Control
## Preview by default; Main can enable the campaign selection flow.
signal fight_requested(level: int)
signal close_requested
const Catalog = preload("res://Scripts/Campaign/ArenaICatalog.gd")
const FX = preload("res://Scripts/UI/CampaignArenaFX.gd")
const Road = preload("res://Scripts/Campaign/ArenaIMapPath.gd")
const BossRules = preload("res://Scripts/Campaign/ArenaIBossRules.gd")
const Widgets = preload("res://Scripts/Campaign/ArenaIWidgets.gd")
const DNAItems = preload("res://Scripts/World/BreedDnaItems.gd")
const ASH = preload("res://Assets/VFX/ThirdParty/GodotVFXLibrary/AshParticles.tscn")
const MAP = preload("res://Assets/UI/Campaign/ArenaI/Map.png")
const NODE = preload("res://Assets/UI/Campaign/ArenaI/Node.png")
const BOSS = preload("res://Assets/UI/Campaign/ArenaI/BossNode.png")
var _data: Dictionary = {}
var _page := 0
var _selected := 1
var _stage: Control
var _ash: CPUParticles2D
var _nodes: Control
var _info: VBoxContainer
var _page_label: Label
var _sections: BoxContainer
var _detail: PanelContainer
var _campaign_mode := false
var _blocked := false
var _highest_cleared := 0
var _notice := ""

func configure_campaign(highest_cleared: int, notice: String = "") -> void:
	_campaign_mode = true
	_blocked = highest_cleared < 0
	_highest_cleared = clampi(highest_cleared, 0, 100)
	_selected = mini(100, _highest_cleared + 1)
	_page = (_selected - 1) / 10
	_notice = notice

func _ready() -> void:
	var result := Catalog.load_catalog(GameManager.mutant_catalog)
	if result.get("ok", false):
		_data = result.data
	_build()
	get_viewport().size_changed.connect(_update_layout)
	_update_layout()
	_refresh()

func _label(text: String, font_size: int = 16, color: Color = Color("ede7dd")) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func _box() -> StyleBoxTexture:
	return Widgets.panel()

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color("0b111d")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 16)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)
	var heading := HBoxContainer.new()
	root.add_child(heading)
	var title := _label("ARENA I · THE EMBER CRUCIBLE", 24, Color("f5cd89"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	if _campaign_mode:
		var back := Button.new()
		back.text = "BACK"
		back.custom_minimum_size = Vector2(90, 44)
		Widgets.skin_button(back)
		back.pressed.connect(func() -> void: close_requested.emit())
		heading.add_child(back)
	var message := _notice if not _notice.is_empty() else ("Clear levels in order. Replays award smaller repeat rewards." if _campaign_mode else "PREVIEW ONLY · Combat and rewards are not connected in this scene.")
	root.add_child(_label(message, 14, Color("ffbd77")))
	if _campaign_mode:
		var progress_row := HBoxContainer.new()
		progress_row.add_theme_constant_override("separation", 10)
		root.add_child(progress_row)
		var progress_caption := _label("CAMPAIGN PROGRESS", 13, Color("e8c995"))
		progress_caption.autowrap_mode = TextServer.AUTOWRAP_OFF
		progress_row.add_child(progress_caption)
		var progress := ProgressBar.new()
		progress.max_value = 100
		progress.value = _highest_cleared
		progress.show_percentage = false
		progress.custom_minimum_size = Vector2(70, 12)
		progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var empty_style := StyleBoxFlat.new()
		empty_style.bg_color = Color("152333")
		empty_style.set_corner_radius_all(4)
		empty_style.set_border_width_all(1)
		empty_style.border_color = Color("826440")
		progress.add_theme_stylebox_override("background", empty_style)
		var fill_style := StyleBoxFlat.new()
		fill_style.bg_color = Color("d89035")
		fill_style.set_corner_radius_all(4)
		progress.add_theme_stylebox_override("fill", fill_style)
		progress_row.add_child(progress)
		var progress_count := _label("%d / 100" % _highest_cleared if not _blocked else "UNAVAILABLE", 13, Color("e8c995"))
		progress_count.autowrap_mode = TextServer.AUTOWRAP_OFF
		progress_row.add_child(progress_count)
	_sections = BoxContainer.new()
	_sections.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sections.add_theme_constant_override("separation", 12)
	root.add_child(_sections)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sections.add_child(left)
	_stage = Control.new()
	_stage.custom_minimum_size = Vector2(300, 180)
	_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.clip_contents = true
	left.add_child(_stage)
	var backdrop := TextureRect.new()
	backdrop.texture = MAP
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var ambient := FX.new()
	ambient.effect = 0
	ambient.intensity = 0.45
	ambient.enable_heat_shader = true
	_stage.add_child(ambient)
	ambient.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# MIT-licensed Godot VFX Library ash, constrained to the map layer.
	_ash = ASH.instantiate() as CPUParticles2D
	_ash.amount = 12
	_ash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_ash.modulate = Color(1.0, 0.72, 0.46, 0.38)
	_stage.add_child(_ash)
	_stage.resized.connect(_layout_ash)
	_layout_ash()
	var road := Road.new()
	_stage.add_child(road)
	road.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_nodes = Control.new()
	_nodes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_nodes)
	_nodes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.resized.connect(_place_nodes)
	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_child(nav)
	var previous := Button.new()
	previous.text = "◀ PREVIOUS"
	previous.custom_minimum_size = Vector2(130, 44)
	Widgets.skin_button(previous)
	previous.pressed.connect(_change_page.bind(-1))
	nav.add_child(previous)
	_page_label = _label("", 16)
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(_page_label)
	var next := Button.new()
	next.text = "NEXT ▶"
	next.custom_minimum_size = Vector2(130, 44)
	Widgets.skin_button(next)
	next.pressed.connect(_change_page.bind(1))
	nav.add_child(next)
	_detail = PanelContainer.new()
	_detail.custom_minimum_size.x = 250
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail.size_flags_stretch_ratio = 0.42
	_detail.add_theme_stylebox_override("panel", _box())
	_sections.add_child(_detail)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_detail.add_child(scroll)
	_info = VBoxContainer.new()
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.add_theme_constant_override("separation", 8)
	scroll.add_child(_info)

func _update_layout() -> void:
	if not _sections or not _detail:
		return
	_sections.vertical = get_viewport_rect().size.x < 760.0
	_detail.custom_minimum_size.x = 0.0 if _sections.vertical else 250.0

func _exit_tree() -> void:
	if get_viewport() and get_viewport().size_changed.is_connected(_update_layout):
		get_viewport().size_changed.disconnect(_update_layout)

func _change_page(delta: int) -> void:
	_page = clampi(_page + delta, 0, 9)
	_selected = _page * 10 + 1
	_refresh()

func _refresh() -> void:
	if not _nodes or not _info:
		return
	for child in _nodes.get_children():
		_nodes.remove_child(child)
		child.queue_free()
	for child in _info.get_children():
		_info.remove_child(child)
		child.queue_free()
	_page_label.text = "LEVELS %d–%d / 100" % [_page * 10 + 1, _page * 10 + 10]
	if _data.is_empty():
		_info.add_child(_label("Campaign data unavailable."))
		return
	for i in range(10):
		var number := _page * 10 + i + 1
		var data: Dictionary = _data.levels[number - 1]
		var btn := Button.new()
		btn.name = "Level%d" % number
		btn.flat = true
		btn.custom_minimum_size = Vector2(62, 62)
		btn.tooltip_text = "Preview level %d%s" % [number, " · boss" if data.boss else ""]
		btn.pressed.connect(_select.bind(number))
		_nodes.add_child(btn)
		var image := TextureRect.new()
		image.texture = BOSS if data.boss else NODE
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _campaign_mode and number > _highest_cleared + 1:
			image.modulate = Color(0.38, 0.38, 0.42, 0.8)
		btn.add_child(image)
		image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var number_label := _label(str(number), 19, Color.WHITE)
		number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		number_label.add_theme_color_override("font_outline_color", Color.BLACK)
		number_label.add_theme_constant_override("outline_size", 5)
		number_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(number_label)
		number_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if _campaign_mode and number <= _highest_cleared:
			btn.tooltip_text += " · cleared"
			var check := _label("✓", 17, Color("adffb4"))
			check.mouse_filter = Control.MOUSE_FILTER_IGNORE
			check.add_theme_color_override("font_outline_color", Color.BLACK)
			check.add_theme_constant_override("outline_size", 3)
			btn.add_child(check)
			check.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		elif _campaign_mode and number > _highest_cleared + 1:
			btn.tooltip_text += " · locked"
		if number == _selected:
			var effect := FX.new()
			effect.effect = 2 if data.boss else 1
			if data.boss:
				effect.ember_color = Color("ff4934")
			btn.add_child(effect)
			effect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_place_nodes()
	var selected: Dictionary = _data.levels[_selected - 1]
	_info.add_child(_label("LEVEL %d%s" % [_selected, " · BOSS" if selected.boss else ""], 21, Color("ffcd83")))
	if _campaign_mode:
		var state := "CLEARED · REPLAY" if _selected <= _highest_cleared else ("AVAILABLE" if _selected == _highest_cleared + 1 else "LOCKED · CLEAR THE PREVIOUS LEVEL")
		_info.add_child(_label(state, 15, Color("f5cd89")))
	_info.add_child(_label("Suggested mutant level: %d" % int(selected.recommended_level)))
	if selected.boss:
		_info.add_child(_label(BossRules.description(BossRules.for_level(_selected)), 15, Color("ffb884")))
	for i in range(selected.waves.size()):
		var wave: Dictionary = selected.waves[i]
		_info.add_child(_label("WAVE %d · %d ENEMIES" % [i + 1, wave.enemies.size()], 14, Color("f8d592")))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		_info.add_child(row)
		for index in range(wave.enemies.size()):
			var identity: String = wave.enemies[index]
			var mutant: Dictionary = GameManager.mutant_catalog.get(identity, {})
			row.add_child(Widgets.fighter_card(mutant, index == int(wave.boss_slot)))
	_info.add_child(_label("FIRST-CLEAR REWARDS · PREVIEW", 15, Color("f8d592")))
	for reward in selected.first_clear_rewards:
		match str(reward.get("type", "")):
			"gold": _info.add_child(Widgets.reward_row("Gold: %d" % int(reward.amount), "res://Assets/UI/Icons/Icon_Coin_Gold.png"))
			"mutant_xp": _info.add_child(Widgets.reward_row("Mutant XP: %d" % int(reward.amount)))
			"item":
				var item := DNAItems.item_data(str(reward.item_id))
				_info.add_child(Widgets.reward_row("%s ×%d" % [str(item.get("name", reward.item_id)), int(reward.amount)], str(item.get("icon", ""))))
			"larva":
				var mutant: Dictionary = GameManager.mutant_catalog.get(str(reward.mutant_id), {})
				_info.add_child(Widgets.reward_row("%s larva ×%d" % [str(mutant.get("name", reward.mutant_id)), int(reward.amount)], "res://Assets/UI/Theme/Item_Larva.png"))
			"building": _info.add_child(Widgets.reward_row("%s ×%d (level 1)" % [str(reward.building_id), int(reward.amount)], "res://Assets/UI/Icons/Icon_Build_Hammer.png"))
	_info.add_child(_label("REPEAT REWARDS", 15, Color("f8d592")))
	for reward in selected.repeat_rewards:
		if reward.get("type") == "gold":
			_info.add_child(Widgets.reward_row("Gold: %d" % int(reward.amount), "res://Assets/UI/Icons/Icon_Coin_Gold.png"))
	var fight := Button.new()
	fight.text = ("REPLAY" if _selected <= _highest_cleared else "FIGHT") if _campaign_mode else "COMBAT NOT CONNECTED"
	fight.disabled = not _campaign_mode or _blocked or _selected > _highest_cleared + 1
	if _campaign_mode:
		fight.pressed.connect(func() -> void: fight_requested.emit(_selected))
	fight.custom_minimum_size.y = 48
	Widgets.skin_button(fight, true)
	_info.add_child(fight)
	if not fight.disabled:
		var button_fx := FX.new()
		button_fx.effect = 3
		fight.add_child(button_fx)
		button_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _select(number: int) -> void:
	_selected = number
	_refresh()
	# _refresh rebuilds nodes, so attach to the new selected button, never the
	# button that was just removed. Boss warnings are purely informational.
	var selected_button: Button = _nodes.get_node_or_null("Level%d" % number) as Button
	if selected_button and number > 0 and number <= _data.levels.size():
		var selected_data: Dictionary = _data.levels[number - 1]
		preload("res://Scripts/UI/VFXOneShot.gd").button_accent(selected_button, "node", 4 if bool(selected_data.get("boss", false)) else 3)

func _layout_ash() -> void:
	if not _stage or not _ash:
		return
	_ash.position = Vector2(_stage.size.x * 0.5, _stage.size.y * 0.93)
	_ash.emission_rect_extents = Vector2(maxf(1.0, _stage.size.x * 0.44), 4.0)

func _place_nodes() -> void:
	if not _nodes:
		return
	var children := _nodes.get_children()
	for i in range(children.size()):
		var node := children[i] as Control
		if not node:
			continue
		var row := i / 5
		var column := i % 5 if row == 0 else 4 - i % 5
		var x := (float(column) + 0.5) * _nodes.size.x / 5.0
		var y := _nodes.size.y * (0.34 if row == 0 else 0.70) + sin(float(i) * 1.7) * _nodes.size.y * 0.04
		var side := clampf(minf(_nodes.size.x / 6.0, _nodes.size.y / 3.5), 38.0, 72.0)
		node.size = Vector2(side, side)
		node.position = Vector2(x, y) - node.size * 0.5
