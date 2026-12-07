extends CanvasLayer

const FANTASY_THEME_PATH: String = "res://Assets/UI/FantasyTheme.tres"
const SETTINGS_SCENE_PATH: String = "res://Scenes/UI/SettingsMenu.tscn"

@onready var building_manager: BuildingManager = get_parent().get_node_or_null("BuildingManager") as BuildingManager

var game_data: Dictionary = {}
var ui_theme: Theme
var fantasy_theme: Theme

# Unified Top HUD Bar
var top_hud_bar: PanelContainer
var gold_pill: PanelContainer
var gold_label: Label
var gems_label: Label
var day_clock_label: Label
var builders_label: Label
var style_label: Label
var league_label: Label
var settings_gear_button: Button

# Quest Tracker
var quest_title_label: Label
var quest_progress_label: Label

# Standardized Bottom Navigation Bar + Auto-Hide Support
var bottom_nav_panel: PanelContainer
var bottom_nav_row: HBoxContainer
var _bottom_fade_tween: Tween

# Slide-In Bottom Toast Notification
var toast_panel: PanelContainer
var toast_label: Label
var _toast_tween: Tween

# In-Game Clock / Day Cycle State
var elapsed_day_seconds: float = 0.0
const DAY_DURATION_SEC: float = 90.0
var current_day_number: int = 1

func _ready() -> void:
	var file := FileAccess.open("res://Data/game_data.json", FileAccess.READ)
	if file:
		var json_string: String = file.get_as_text()
		file.close()
		var json := JSON.new()
		if json.parse(json_string) == OK and json.data is Dictionary:
			game_data = json.data

	ui_theme = create_mobile_theme()
	if ResourceLoader.exists(FANTASY_THEME_PATH):
		fantasy_theme = load(FANTASY_THEME_PATH) as Theme

	_setup_unified_top_hud()
	_setup_quest_tracker_hud()
	_ensure_sub_modals()
	_setup_standardized_bottom_nav()
	_setup_slide_toast()

	# Connect Economy, Gems, Builders, Style, Achievements, League, Upgrades & Gold Collection
	GameManager.gold_changed.connect(func(_g: int): _refresh_gold_pill())
	GameManager.gold_cap_changed.connect(func(_g: int, _c: int): _refresh_gold_pill())
	GameManager.gems_changed.connect(_on_gems_changed)
	GameManager.builders_changed.connect(_on_builders_changed)
	GameManager.purchase_failed.connect(_on_purchase_failed)
	GameManager.style_score_changed.connect(_on_style_score_changed)
	GameManager.quest_updated.connect(_on_quest_updated)
	GameManager.quest_completed.connect(_on_quest_completed)
	GameManager.arena_league_changed.connect(_on_arena_league_changed)
	GameManager.building_upgraded.connect(_on_building_upgraded_toast)
	GameManager.gold_collected_from_building.connect(_on_gold_collected_floating_text)
	if AchievementManager:
		AchievementManager.achievement_unlocked.connect(_on_achievement_unlocked)

	# Initial refresh
	_refresh_gold_pill()
	_on_gems_changed(GameManager.premium_gems)
	_on_builders_changed(GameManager.get_builders_available(), GameManager.builders_total)
	_on_style_score_changed(GameManager.style_score, GameManager.gold_generation_multiplier)
	_on_arena_league_changed(GameManager.arena_wins, GameManager.get_current_league())
	_on_quest_updated(GameManager.current_quest)
	_refresh_day_clock()

func _process(delta: float) -> void:
	elapsed_day_seconds += delta
	@warning_ignore("narrowing_conversion")
	var new_day: int = 1 + int(floor(elapsed_day_seconds / DAY_DURATION_SEC))
	if new_day != current_day_number:
		current_day_number = new_day
	_refresh_day_clock()

func _refresh_day_clock() -> void:
	if not day_clock_label:
		return
	var cycle_frac: float = fmod(elapsed_day_seconds, DAY_DURATION_SEC) / DAY_DURATION_SEC
	var hour_24: int = (6 + int(floor(cycle_frac * 24.0))) % 24
	var minute_60: int = int(floor(fmod(cycle_frac * 1440.0, 60.0)))
	var phase: String = "Dawn" if hour_24 < 10 else ("Sun" if hour_24 < 18 else ("Dusk" if hour_24 < 21 else "Night"))
	day_clock_label.text = "Day %d • %02d:%02d (%s)" % [current_day_number, hour_24, minute_60, phase]

func _ensure_sub_modals() -> void:
	if not has_node("BuildingInfoPanel"):
		var bip_scene: PackedScene = load("res://BuildingInfoPanel.tscn") as PackedScene
		if bip_scene:
			var bip: BuildingInfoPanel = bip_scene.instantiate() as BuildingInfoPanel
			bip.building_manager = building_manager
			add_child(bip)

	var parent_map: Node = get_parent()
	if not parent_map:
		return

	if not parent_map.has_node("DNASplicerUI"):
		var splicer_scene: PackedScene = load("res://Scenes/UI/DNASplicerUI.tscn") as PackedScene
		if splicer_scene:
			parent_map.add_child.call_deferred(splicer_scene.instantiate())

	if not parent_map.has_node("RosterUI"):
		var roster_scene: PackedScene = load("res://Scenes/UI/RosterUI.tscn") as PackedScene
		if roster_scene:
			parent_map.add_child.call_deferred(roster_scene.instantiate())

	if not parent_map.has_node("AchievementsUI"):
		var ach_scene: PackedScene = load("res://Scenes/UI/AchievementsUI.tscn") as PackedScene
		if ach_scene:
			parent_map.add_child.call_deferred(ach_scene.instantiate())

	if not parent_map.has_node("DailyLoginUI"):
		var dl_scene: PackedScene = load("res://Scenes/UI/DailyLoginUI.tscn") as PackedScene
		if dl_scene:
			parent_map.add_child.call_deferred(dl_scene.instantiate())

static func create_mobile_theme() -> Theme:
	var theme := Theme.new()

	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color("0c1c36")
	panel_sb.bg_color.a = 0.95
	panel_sb.border_color = Color("e0b243")
	panel_sb.set_border_width_all(3)
	panel_sb.set_corner_radius_all(16)
	panel_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	panel_sb.shadow_size = 12
	panel_sb.shadow_offset = Vector2(0, 6)
	panel_sb.content_margin_left = 18.0
	panel_sb.content_margin_right = 18.0
	panel_sb.content_margin_top = 16.0
	panel_sb.content_margin_bottom = 16.0
	theme.set_stylebox("panel", "PanelContainer", panel_sb)

	# Prefer custom generated stone/gold StyleBoxTexture buttons when available!
	var normal_tex_path: String = "res://Assets/UI/ui_button_normal.png"
	var hover_tex_path: String = "res://Assets/UI/ui_button_hover.png"

	var btn_normal: StyleBox
	var btn_hover: StyleBox
	var btn_pressed: StyleBox
	var btn_disabled: StyleBox

	if ResourceLoader.exists(normal_tex_path) and ResourceLoader.exists(hover_tex_path):
		var sb_n := StyleBoxTexture.new()
		sb_n.texture = load(normal_tex_path) as Texture2D
		sb_n.texture_margin_left = 28.0
		sb_n.texture_margin_top = 22.0
		sb_n.texture_margin_right = 28.0
		sb_n.texture_margin_bottom = 22.0
		sb_n.content_margin_left = 16.0
		sb_n.content_margin_right = 16.0
		sb_n.content_margin_top = 10.0
		sb_n.content_margin_bottom = 10.0

		var sb_h := StyleBoxTexture.new()
		sb_h.texture = load(hover_tex_path) as Texture2D
		sb_h.texture_margin_left = 28.0
		sb_h.texture_margin_top = 22.0
		sb_h.texture_margin_right = 28.0
		sb_h.texture_margin_bottom = 22.0
		sb_h.content_margin_left = 16.0
		sb_h.content_margin_right = 16.0
		sb_h.content_margin_top = 10.0
		sb_h.content_margin_bottom = 10.0

		var sb_p := sb_h.duplicate() as StyleBoxTexture
		sb_p.modulate_color = Color(0.86, 0.82, 0.74, 1.0)

		var sb_d := sb_n.duplicate() as StyleBoxTexture
		sb_d.modulate_color = Color(0.46, 0.48, 0.52, 0.85)

		btn_normal = sb_n
		btn_hover = sb_h
		btn_pressed = sb_p
		btn_disabled = sb_d
	else:
		var flat_n := StyleBoxFlat.new()
		flat_n.bg_color = Color("163461")
		flat_n.border_color = Color("d9a838")
		flat_n.set_border_width_all(2)
		flat_n.set_corner_radius_all(12)
		flat_n.content_margin_left = 14.0
		flat_n.content_margin_right = 14.0
		flat_n.content_margin_top = 9.0
		flat_n.content_margin_bottom = 9.0
		var flat_h := flat_n.duplicate() as StyleBoxFlat
		flat_h.bg_color = Color("214b8a")
		btn_normal = flat_n
		btn_hover = flat_h
		btn_pressed = flat_n
		btn_disabled = flat_n

	for ctrl_type in ["Button", "OptionButton"]:
		theme.set_stylebox("normal", ctrl_type, btn_normal)
		theme.set_stylebox("hover", ctrl_type, btn_hover)
		theme.set_stylebox("pressed", ctrl_type, btn_pressed)
		theme.set_stylebox("focus", ctrl_type, btn_hover)
		theme.set_stylebox("disabled", ctrl_type, btn_disabled)
		theme.set_color("font_color", ctrl_type, Color("fff6db"))
		theme.set_color("font_hover_color", ctrl_type, Color("ffffff"))
		theme.set_color("font_pressed_color", ctrl_type, Color("ffd56b"))
		theme.set_color("font_disabled_color", ctrl_type, Color("7d8799"))
		theme.set_font_size("font_size", ctrl_type, 15)

	theme.set_color("font_color", "Label", Color("f7f2e4"))
	theme.set_color("font_shadow_color", "Label", Color(0.0, 0.0, 0.0, 0.65))
	theme.set_constant("shadow_offset_x", "Label", 1)
	theme.set_constant("shadow_offset_y", "Label", 2)
	theme.set_font_size("font_size", "Label", 15)

	var tab_panel := StyleBoxFlat.new()
	tab_panel.bg_color = Color("091529")
	tab_panel.border_color = Color("3b649c")
	tab_panel.set_border_width_all(2)
	tab_panel.set_corner_radius_all(12)
	tab_panel.content_margin_left = 16.0
	tab_panel.content_margin_right = 16.0
	tab_panel.content_margin_top = 16.0
	tab_panel.content_margin_bottom = 16.0
	theme.set_stylebox("panel", "TabContainer", tab_panel)

	var tab_selected := StyleBoxFlat.new()
	tab_selected.bg_color = Color("1f4987")
	tab_selected.border_color = Color("ffd257")
	tab_selected.border_width_top = 3
	tab_selected.border_width_left = 2
	tab_selected.border_width_right = 2
	tab_selected.border_width_bottom = 0
	tab_selected.corner_radius_top_left = 10
	tab_selected.corner_radius_top_right = 10
	tab_selected.content_margin_left = 20.0
	tab_selected.content_margin_right = 20.0
	tab_selected.content_margin_top = 9.0
	tab_selected.content_margin_bottom = 9.0

	var tab_unselected := StyleBoxFlat.new()
	tab_unselected.bg_color = Color("102547")
	tab_unselected.border_color = Color("34578a")
	tab_unselected.border_width_top = 2
	tab_unselected.border_width_left = 1
	tab_unselected.border_width_right = 1
	tab_unselected.corner_radius_top_left = 10
	tab_unselected.corner_radius_top_right = 10
	tab_unselected.content_margin_left = 18.0
	tab_unselected.content_margin_right = 18.0
	tab_unselected.content_margin_top = 9.0
	tab_unselected.content_margin_bottom = 9.0

	var tab_hovered := tab_unselected.duplicate() as StyleBoxFlat
	tab_hovered.bg_color = Color("18386b")
	tab_hovered.border_color = Color("d9a838")

	for ctrl_type in ["TabContainer", "TabBar"]:
		theme.set_stylebox("tab_selected", ctrl_type, tab_selected)
		theme.set_stylebox("tab_unselected", ctrl_type, tab_unselected)
		theme.set_stylebox("tab_hovered", ctrl_type, tab_hovered)
		theme.set_color("font_selected_color", ctrl_type, Color("ffd86b"))
		theme.set_color("font_unselected_color", ctrl_type, Color("a9c1e8"))
		theme.set_color("font_hovered_color", ctrl_type, Color("ffffff"))
		theme.set_font_size("font_size", ctrl_type, 16)

	return theme

func _make_pill(border_col: Color, font_col: Color) -> Array:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("0a172b")
	sb.bg_color.a = 0.92
	sb.border_color = border_col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(16)
	sb.content_margin_left = 11.0
	sb.content_margin_right = 11.0
	sb.content_margin_top = 5.0
	sb.content_margin_bottom = 5.0

	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", sb)
	var lbl := Label.new()
	lbl.add_theme_color_override("font_color", font_col)
	lbl.add_theme_font_size_override("font_size", 13)
	badge.add_child(lbl)
	return [badge, lbl]

# --- UNIFIED TOP HUD BAR (Responsive PRESET_TOP_WIDE for 16:9 & 18:9 Mobile) ---

func _setup_unified_top_hud() -> void:
	top_hud_bar = PanelContainer.new()
	top_hud_bar.name = "TopHUDBar"
	top_hud_bar.theme = ui_theme
	top_hud_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_hud_bar.offset_left = 10.0
	top_hud_bar.offset_right = -10.0
	top_hud_bar.offset_top = 8.0
	top_hud_bar.offset_bottom = 56.0

	var bar_sb := StyleBoxFlat.new()
	bar_sb.bg_color = Color(0.04, 0.09, 0.18, 0.88)
	bar_sb.border_color = Color("d9a838")
	bar_sb.set_border_width_all(2)
	bar_sb.set_corner_radius_all(14)
	bar_sb.content_margin_left = 12.0
	bar_sb.content_margin_right = 12.0
	bar_sb.content_margin_top = 5.0
	bar_sb.content_margin_bottom = 5.0
	top_hud_bar.add_theme_stylebox_override("panel", bar_sb)
	add_child(top_hud_bar)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	top_hud_bar.add_child(row)

	var gold_pair: Array = _make_pill(Color("f2c14e"), Color("ffd86b"))
	gold_pill = gold_pair[0]
	gold_label = gold_pair[1]
	row.add_child(gold_pill)

	var gem_pair: Array = _make_pill(Color("5ce1e6"), Color("9ef7ff"))
	gems_label = gem_pair[1]
	row.add_child(gem_pair[0])

	var clock_pair: Array = _make_pill(Color("ffd257"), Color("fff2c4"))
	day_clock_label = clock_pair[1]
	row.add_child(clock_pair[0])

	var bld_pair: Array = _make_pill(Color("7dff9b"), Color("b8ffca"))
	builders_label = bld_pair[1]
	row.add_child(bld_pair[0])

	var style_pair: Array = _make_pill(Color("c58aff"), Color("ebd1ff"))
	style_label = style_pair[1]
	row.add_child(style_pair[0])

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	var lg_pair: Array = _make_pill(Color("ff9e57"), Color("ffd1a8"))
	league_label = lg_pair[1]
	row.add_child(lg_pair[0])

	var ach_btn := Button.new()
	ach_btn.name = "TopAchievementsButton"
	ach_btn.text = "Trophies"
	ach_btn.tooltip_text = "Open Sanctuary Trophies & Achievements"
	ach_btn.custom_minimum_size = Vector2(98, 36)
	ach_btn.pressed.connect(_on_achievements_pressed)
	row.add_child(ach_btn)

	settings_gear_button = Button.new()
	settings_gear_button.name = "SettingsGearButton"
	settings_gear_button.text = "⚙ Settings"
	settings_gear_button.tooltip_text = "Open Audio & Game Settings"
	settings_gear_button.custom_minimum_size = Vector2(108, 36)
	settings_gear_button.pressed.connect(_on_settings_gear_pressed)
	row.add_child(settings_gear_button)

func _setup_quest_tracker_hud() -> void:
	var quest_card := PanelContainer.new()
	quest_card.name = "QuestTrackerCard"
	quest_card.theme = ui_theme
	quest_card.anchor_left = 1.0
	quest_card.anchor_right = 1.0
	quest_card.anchor_top = 0.0
	quest_card.anchor_bottom = 0.0
	quest_card.offset_left = -325.0
	quest_card.offset_right = -12.0
	quest_card.offset_top = 64.0
	quest_card.offset_bottom = 138.0

	var q_sb := StyleBoxFlat.new()
	q_sb.bg_color = Color("0c1e3b")
	q_sb.bg_color.a = 0.92
	q_sb.border_color = Color("ffd257")
	q_sb.set_border_width_all(2)
	q_sb.set_corner_radius_all(12)
	q_sb.content_margin_left = 12.0
	q_sb.content_margin_right = 12.0
	q_sb.content_margin_top = 6.0
	q_sb.content_margin_bottom = 6.0
	quest_card.add_theme_stylebox_override("panel", q_sb)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	quest_card.add_child(vbox)

	quest_title_label = Label.new()
	quest_title_label.text = "QUEST CHAIN"
	quest_title_label.add_theme_color_override("font_color", Color("ffd86b"))
	quest_title_label.add_theme_font_size_override("font_size", 12)
	vbox.add_child(quest_title_label)

	quest_progress_label = Label.new()
	quest_progress_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_progress_label.add_theme_font_size_override("font_size", 12)
	vbox.add_child(quest_progress_label)

	add_child(quest_card)

# --- STANDARDIZED BOTTOM NAVIGATION BAR ("Shop", "Army/Roster", "Attack/Battle", "Base") ---

func _setup_standardized_bottom_nav() -> void:
	# Hide legacy HBoxContainer buttons so the standardized Bottom Nav Bar cleanly replaces them
	var legacy_hbox: HBoxContainer = get_node_or_null("HBoxContainer") as HBoxContainer
	if legacy_hbox:
		legacy_hbox.visible = false

	bottom_nav_panel = PanelContainer.new()
	bottom_nav_panel.name = "BottomNavBar"
	bottom_nav_panel.theme = fantasy_theme if fantasy_theme else ui_theme
	bottom_nav_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_nav_panel.offset_left = 140.0
	bottom_nav_panel.offset_right = -140.0
	bottom_nav_panel.offset_top = -78.0
	bottom_nav_panel.offset_bottom = -10.0

	var nav_sb := StyleBoxFlat.new()
	nav_sb.bg_color = Color(0.05, 0.09, 0.17, 0.90)
	nav_sb.border_color = Color("d9a838")
	nav_sb.set_border_width_all(2)
	nav_sb.set_corner_radius_all(16)
	nav_sb.content_margin_left = 14.0
	nav_sb.content_margin_right = 14.0
	nav_sb.content_margin_top = 7.0
	nav_sb.content_margin_bottom = 7.0
	bottom_nav_panel.add_theme_stylebox_override("panel", nav_sb)
	add_child(bottom_nav_panel)

	bottom_nav_row = HBoxContainer.new()
	bottom_nav_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom_nav_row.add_theme_constant_override("separation", 14)
	bottom_nav_panel.add_child(bottom_nav_row)

	var shop_tab := Button.new()
	shop_tab.name = "NavShopButton"
	shop_tab.text = "Shop"
	shop_tab.tooltip_text = "Construct Economy, Military, Habitat & Lab Buildings"
	shop_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_tab.custom_minimum_size = Vector2(150, 48)
	shop_tab.pressed.connect(_on_shop_pressed)
	bottom_nav_row.add_child(shop_tab)

	var roster_tab := Button.new()
	roster_tab.name = "NavRosterButton"
	roster_tab.text = "Army/Roster"
	roster_tab.tooltip_text = "Inspect, Level Up, Feed & Merge Your Mutants"
	roster_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roster_tab.custom_minimum_size = Vector2(150, 48)
	roster_tab.pressed.connect(_on_roster_pressed)
	bottom_nav_row.add_child(roster_tab)

	var battle_tab := Button.new()
	battle_tab.name = "NavBattleButton"
	battle_tab.text = "Attack/Battle"
	battle_tab.tooltip_text = "Enter the 3v3 Neon Colosseum Arena"
	battle_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	battle_tab.custom_minimum_size = Vector2(165, 48)
	battle_tab.pressed.connect(_on_fight_pressed)
	bottom_nav_row.add_child(battle_tab)

	var base_tab := Button.new()
	base_tab.name = "NavBaseButton"
	base_tab.text = "Base"
	base_tab.tooltip_text = "Recenter Camera on Your Sanctuary Citadel"
	base_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	base_tab.custom_minimum_size = Vector2(140, 48)
	base_tab.pressed.connect(_on_base_tab_pressed)
	bottom_nav_row.add_child(base_tab)

# --- AUTO-HIDE HUD ON MAP PANNING (20% while dragging, 100% when stopped) ---

func set_map_panning_active(panning: bool) -> void:
	if not bottom_nav_panel:
		return
	var target_alpha: float = 0.20 if panning else 1.0
	if _bottom_fade_tween and _bottom_fade_tween.is_valid():
		_bottom_fade_tween.kill()
	_bottom_fade_tween = create_tween()
	_bottom_fade_tween.tween_property(bottom_nav_panel, "modulate:a", target_alpha, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

# --- FLOATING RESOURCE TEXT ("+50" next to Top HUD Gold Counter) ---

func _on_gold_collected_floating_text(amount: int) -> void:
	if amount <= 0 or not gold_pill:
		return

	var float_lbl := Label.new()
	float_lbl.text = "+%d" % amount
	float_lbl.add_theme_font_size_override("font_size", 18)
	float_lbl.add_theme_color_override("font_color", Color("6bff95"))
	float_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	float_lbl.add_theme_constant_override("shadow_offset_x", 1)
	float_lbl.add_theme_constant_override("shadow_offset_y", 2)
	add_child(float_lbl)

	var start_pos: Vector2 = gold_pill.get_global_rect().position + Vector2(gold_pill.size.x * 0.45, gold_pill.size.y + 4.0)
	float_lbl.position = start_pos

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(float_lbl, "position:y", start_pos.y - 34.0, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(float_lbl, "modulate:a", 0.0, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(float_lbl.queue_free)

# --- SLIDE-IN BOTTOM TOAST NOTIFICATION SYSTEM ---

func _setup_slide_toast() -> void:
	toast_panel = PanelContainer.new()
	toast_panel.name = "ToastBanner"
	toast_panel.theme = fantasy_theme if fantasy_theme else ui_theme
	toast_panel.anchor_left = 0.5
	toast_panel.anchor_right = 0.5
	toast_panel.anchor_top = 1.0
	toast_panel.anchor_bottom = 1.0
	toast_panel.offset_left = -220.0
	toast_panel.offset_right = 220.0
	toast_panel.offset_top = 12.0
	toast_panel.offset_bottom = 62.0
	toast_panel.visible = false
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_panel)

	toast_label = Label.new()
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.add_theme_font_size_override("font_size", 15)
	toast_panel.add_child(toast_label)

func show_toast(msg: String, col: Color = Color("ffd86b")) -> void:
	_show_toast(msg, col)

func _show_toast(msg: String, col: Color) -> void:
	if not toast_panel or not toast_label:
		return

	toast_label.text = msg
	toast_label.add_theme_color_override("font_color", col)
	toast_panel.visible = true
	toast_panel.modulate.a = 1.0
	toast_panel.offset_top = 12.0
	toast_panel.offset_bottom = 62.0

	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()

	_toast_tween = create_tween()
	_toast_tween.tween_property(toast_panel, "offset_top", -138.0, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_toast_tween.parallel().tween_property(toast_panel, "offset_bottom", -88.0, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_toast_tween.tween_interval(2.0)
	_toast_tween.tween_property(toast_panel, "offset_top", 12.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_toast_tween.parallel().tween_property(toast_panel, "offset_bottom", 62.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_toast_tween.parallel().tween_property(toast_panel, "modulate:a", 0.0, 0.22)
	_toast_tween.tween_callback(func():
		if is_instance_valid(toast_panel):
			toast_panel.visible = false
	)

# --- UI SIGNAL HANDLERS ---

func _refresh_gold_pill() -> void:
	if gold_label:
		gold_label.text = "Gold: %d / %d" % [GameManager.current_gold, GameManager.max_gold_capacity]

func _on_gems_changed(new_gems: int) -> void:
	if gems_label:
		gems_label.text = "Gems: %d" % new_gems

func _on_builders_changed(avail: int, total: int) -> void:
	if builders_label:
		builders_label.text = "Builders: %d/%d" % [avail, total]

func _on_style_score_changed(score: int, mult: float) -> void:
	if style_label:
		var pct: int = int(round((mult - 1.0) * 100.0))
		style_label.text = "Style: %d (+%d%%)" % [score, pct]

func _on_arena_league_changed(wins: int, league: Dictionary) -> void:
	if league_label:
		league_label.text = "%s (%dW)" % [str(league.get("name", "Bronze")), wins]

func _on_quest_updated(quest: Dictionary) -> void:
	if not quest_progress_label or not quest_title_label:
		return
	if bool(quest.get("completed", false)):
		quest_title_label.text = "QUEST CHAIN COMPLETE!"
		quest_progress_label.text = "%s (Done!)" % str(quest.get("desc", ""))
	else:
		var reward: int = int(quest.get("reward", 500))
		var gems: int = int(quest.get("gem_reward", 5))
		quest_title_label.text = "QUEST #%d  |  +%dG +%d Gems" % [GameManager._quest_index + 1, reward, gems]
		quest_progress_label.text = "%s  [%d / %d]" % [
			str(quest.get("desc", "Complete Objective")),
			int(quest.get("progress", 0)),
			int(quest.get("target", 1))
		]

func _on_quest_completed(quest: Dictionary, reward_gold: int) -> void:
	_show_toast("Quest Complete: %s (+%d Gold!)" % [str(quest.get("desc", "")), reward_gold], Color("6bff95"))

func _on_building_upgraded_toast(b: Building, new_lv: int) -> void:
	var b_name: String = b.building_name if b else "Building"
	_show_toast("Building Upgraded! %s -> Lv.%d" % [b_name, new_lv], Color("6bff95"))

func _on_achievement_unlocked(ach: Dictionary) -> void:
	_show_toast("Achievement Unlocked: %s (+1%% Gold Buff!)" % str(ach.get("title", "")), Color("63f2ff"))

func _on_purchase_failed(reason: String) -> void:
	push_warning("Action blocked: %s" % reason)
	_show_toast(reason, Color("ff8585"))

func _on_settings_gear_pressed() -> void:
	var scene: PackedScene = load(SETTINGS_SCENE_PATH) as PackedScene
	if scene:
		add_child(scene.instantiate())

func _on_shop_pressed() -> void:
	var shop_ui: Node = get_parent().get_node_or_null("ShopUI")
	if shop_ui and shop_ui.has_method("open_shop"):
		shop_ui.open_shop()

func _on_roster_pressed() -> void:
	var r_ui: Node = get_parent().get_node_or_null("RosterUI")
	if r_ui and r_ui.has_method("open_roster"):
		r_ui.open_roster()

func _on_achievements_pressed() -> void:
	var a_ui: Node = get_parent().get_node_or_null("AchievementsUI")
	if a_ui and a_ui.has_method("open_panel"):
		a_ui.open_panel()

func _on_base_tab_pressed() -> void:
	var parent_map: Node = get_parent()
	if not parent_map:
		return
	var shop_ui: Node = parent_map.get_node_or_null("ShopUI")
	if shop_ui and shop_ui.has_method("close_shop"):
		shop_ui.close_shop()
	var roster_ui: Node = parent_map.get_node_or_null("RosterUI")
	if roster_ui and roster_ui.has_method("close_roster"):
		roster_ui.close_roster()
	var cam: Camera2D = parent_map.get_node_or_null("Camera2D") as Camera2D
	if cam:
		var tw: Tween = create_tween()
		tw.tween_property(cam, "position", Vector2.ZERO, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_show_toast("Centered on Sanctuary Base", Color("9ef7ff"))

func _on_fight_pressed() -> void:
	var main_node: Node = get_node_or_null("/root/Main")
	if main_node and main_node.has_method("go_to_combat"):
		main_node.go_to_combat()
