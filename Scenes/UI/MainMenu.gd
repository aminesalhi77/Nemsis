extends Control
class_name MainMenu

## Anchored premium arena front door: Commander left, utilities right,
## wordmark in the sky band, and a centered PLAY plaque above the destination dock.

signal play_requested()

## Panel the world map should raise once it finishes loading ("roster"/"shop"/"").
## Static because the menu scene is freed before the hub exists.
static var pending_panel: String = ""

const UIManagerScript = preload("res://UIManager.gd")
const UIResponsiveScript = preload("res://Scripts/UI/UIResponsive.gd")
const ConfirmDialogScript = preload("res://Scenes/UI/ConfirmationDialog.gd")

const KEY_ART_PATH: String = "res://Assets/UI/Theme/MainMenu_KeyArt.png"
## Magenta-keyed winged wordmark with a clean alpha silhouette.
const LOGO_CLEAN_PATH: String = "res://Assets/UI/Theme/NEMSIS_Logo_Winged.png"
const SETTINGS_SCENE_PATH: String = "res://Scenes/UI/SettingsMenu.tscn"

const MENU_ENTRANCE_TIME: float = 0.55

@onready var background_rect: TextureRect = get_node_or_null("Background") as TextureRect
@onready var logo_art: TextureRect = get_node_or_null("Hand/TitleBlock/LogoArt") as TextureRect
@onready var title_label: Label = get_node_or_null("Hand/TitleBlock/TitleLabel") as Label
@onready var subtitle_label: Label = get_node_or_null("Hand/TitleBlock/SubtitleLabel") as Label
@onready var hand: Control = get_node_or_null("Hand") as Control
@onready var play_button: Button = get_node_or_null("Hand/BottomRail/PlayButton") as Button
@onready var settings_button: Button = get_node_or_null("Hand/TopBar/UtilityRow/SettingsCol/SettingsButton") as Button
@onready var credits_button: Button = get_node_or_null("Hand/TopBar/UtilityRow/CreditsCol/CreditsButton") as Button
@onready var quit_button: Button = get_node_or_null("Hand/TopBar/UtilityRow/QuitCol/QuitButton") as Button
@onready var campaign_button: Button = get_node_or_null("Hand/BottomRail/NavStrip/NavRow/CampaignButton") as Button
@onready var arena_button: Button = get_node_or_null("Hand/BottomRail/NavStrip/NavRow/ArenaButton") as Button
@onready var roster_button: Button = get_node_or_null("Hand/BottomRail/NavStrip/NavRow/RosterButton") as Button
@onready var player_plate: PanelContainer = get_node_or_null("Hand/TopBar/PlayerPlate") as PanelContainer
@onready var avatar_rect: TextureRect = get_node_or_null("Hand/TopBar/Avatar") as TextureRect
@onready var commander_label: Label = get_node_or_null("Hand/TopBar/PlayerPlate/PlayerRow/PlayerInfo/CommanderLabel") as Label
@onready var level_label: Label = get_node_or_null("Hand/TopBar/PlayerPlate/PlayerRow/PlayerInfo/CurrencyMiniRow/GoldMiniBox/LevelLabel") as Label
@onready var title_block: VBoxContainer = get_node_or_null("Hand/TitleBlock") as VBoxContainer
@onready var bottom_rail: Control = get_node_or_null("Hand/BottomRail") as Control
@onready var nav_strip: PanelContainer = get_node_or_null("Hand/BottomRail/NavStrip") as PanelContainer
@onready var version_label: Label = get_node_or_null("VersionLabel") as Label
@onready var embers: Node = get_node_or_null("Embers") as Node
@onready var left_scrim: TextureRect = get_node_or_null("LeftScrim") as TextureRect
@onready var bottom_scrim: TextureRect = get_node_or_null("BottomScrim") as TextureRect
@onready var credits_overlay: Control = get_node_or_null("CreditsOverlay") as Control
@onready var close_credits_button: Button = get_node_or_null("CreditsOverlay/CenterContainer/PanelContainer/VBoxContainer/CloseCreditsButton") as Button

var _is_starting: bool = false
var _settings_layer: Node = null
var _menu_buttons: Array[Button] = []
var _focus_index: int = 0

func _ready() -> void:
	theme = UIManagerScript.create_mobile_theme()
	_setup_background()
	_setup_scrim()
	_apply_logo()
	_style_text()

	# Focus/gamepad order follows the reading order of the screen: the hero action
	# first, then the destination strip, then the utility cluster.
	_menu_buttons = []
	for b in [play_button, campaign_button, arena_button, roster_button,
			settings_button, credits_button, quit_button]:
		if b != null:
			_menu_buttons.append(b)

	if play_button:
		play_button.pressed.connect(_on_play_pressed)
	if campaign_button:
		campaign_button.pressed.connect(_on_campaign_pressed)
	if arena_button:
		arena_button.pressed.connect(_on_campaign_pressed)
	if roster_button:
		roster_button.pressed.connect(_on_roster_pressed)
	if settings_button:
		settings_button.pressed.connect(_on_settings_pressed)
	if credits_button:
		credits_button.pressed.connect(_on_credits_pressed)
	if quit_button:
		quit_button.pressed.connect(_on_quit_pressed)

	_style_menu_chrome()
	if close_credits_button:
		UIManagerScript.style_close_button(close_credits_button, Vector2(44, 44))
		close_credits_button.tooltip_text = "Close credits"
		close_credits_button.pressed.connect(func(): credits_overlay.visible = false)
	if credits_overlay:
		var credits_panel: Control = credits_overlay.get_node_or_null("CenterContainer/PanelContainer") as Control
		if credits_panel:
			UIResponsiveScript.fit_panel(credits_panel, Vector2(620, 360), 18.0)
			credits_panel.add_theme_stylebox_override("panel", UIManagerScript.create_panel_stylebox(28, 24))

	GameManager.gold_changed.connect(_refresh_gold)
	GameManager.gems_changed.connect(_refresh_gems)
	_refresh_gold(GameManager.current_gold)
	_refresh_gems(GameManager.premium_gems)
	_layout_for_viewport()
	get_viewport().size_changed.connect(_layout_for_viewport)

	if SettingsManager:
		SettingsManager.changed.connect(_on_settings_changed)
	_on_settings_changed()

	_play_entrance()

# --- presentation -------------------------------------------------------------

func _setup_background() -> void:
	if background_rect:
		if not background_rect.texture:
			background_rect.texture = load(KEY_ART_PATH) as Texture2D
		background_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		background_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		background_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED

## Gradient scrims fade to transparent before reaching the central character art.
func _setup_scrim() -> void:
	for scrim_name in ["TopScrim", "BottomScrim"]:
		var scrim: TextureRect = get_node(scrim_name) as TextureRect
		var grad := Gradient.new()
		var top: bool = scrim_name == "TopScrim"
		grad.set_color(0, Color(0.025, 0.035, 0.075, 0.64 if top else 0.0))
		grad.set_color(1, Color(0.025, 0.035, 0.075, 0.0 if top else 0.86))
		var tex := GradientTexture2D.new()
		tex.gradient = grad
		tex.width = 8
		tex.height = 256
		tex.fill_from = Vector2(0.5, 0)
		tex.fill_to = Vector2(0.5, 1)
		scrim.texture = tex
		scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE

func _style_menu_chrome() -> void:
	UIManagerScript.style_gold_button(play_button)
	play_button.text = "⚔ PLAY"
	var nav_buttons: Array[Button] = [campaign_button, arena_button, roster_button]
	var nav_icons: Array[String] = ["Campaign_Flag", "Arena_Swords", "Roster_Helmet"]
	for i in range(nav_buttons.size()):
		var btn: Button = nav_buttons[i]
		UIManagerScript.style_themed_button(btn)
		UIManagerScript.style_button_icon(btn, "res://Assets/UI/Icons/Icon_%s.png" % nav_icons[i])
		btn.add_theme_constant_override("h_separation", 10)
	var utilities: Array[Button] = [settings_button, credits_button, quit_button]
	var utility_icons: Array[String] = ["Settings_Gear", "Credits_Scroll", "Quit_Crest"]
	for i in range(utilities.size()):
		UIManagerScript.style_square_icon_button(utilities[i], "res://Assets/UI/Icons/Icon_%s.png" % utility_icons[i])
		utilities[i].tooltip_text = ["Settings", "Credits", "Save and quit"][i]
	if nav_strip:
		nav_strip.add_theme_stylebox_override("panel", UIManagerScript.create_menu_dock_stylebox())
	if player_plate:
		player_plate.add_theme_stylebox_override("panel", UIManagerScript.create_flat_plate_stylebox(
			Color("182235"), Color("D9A84E"), 2, 12, 12, 8))
	if avatar_rect:
		avatar_rect.texture = load(UIManagerScript.UI_COMMANDER_MEDALLION_PATH) as Texture2D
	var info: Node = get_node("Hand/TopBar/PlayerPlate/PlayerRow/PlayerInfo")
	(info.get_node("CurrencyMiniRow/GoldMiniBox/GoldIcon") as TextureRect).texture = load("res://Assets/UI/Icons/Icon_Coin_Gold.png") as Texture2D
	(info.get_node("CurrencyMiniRow/GemMiniBox/GemIcon") as TextureRect).texture = load("res://Assets/UI/Icons/Icon_Gem_Purple.png") as Texture2D
	var currency_row: HBoxContainer = info.get_node("CurrencyMiniRow") as HBoxContainer
	var recess: StyleBoxFlat = UIManagerScript.create_flat_plate_stylebox(
		Color("0B111E"), Color("34425A"), 1, 3, 0, 0)
	recess.shadow_size = 0
	currency_row.draw.connect(func():
		currency_row.draw_style_box(recess, Rect2(Vector2(-3, -1), currency_row.size + Vector2(6, 2)))
	)
	currency_row.resized.connect(currency_row.queue_redraw)
	# Plus badges are decorative: no fake shop action is attached to them.
	for box_name in ["GoldMiniBox", "GemMiniBox"]:
		var badge := Label.new()
		badge.text = "[+]"
		badge.tooltip_text = "Currency balance"
		badge.add_theme_font_size_override("font_size", 9)
		badge.add_theme_color_override("font_color", Color("D9A84E"))
		info.get_node("CurrencyMiniRow/" + box_name).add_child(badge)
	var xp: ProgressBar = info.get_node("XPBar") as ProgressBar
	xp.add_theme_stylebox_override("background", UIManagerScript.create_flat_plate_stylebox(Color("0B111E"), Color("475569"), 1, 3, 0, 0))
	xp.add_theme_stylebox_override("fill", UIManagerScript.create_flat_plate_stylebox(Color("D9A84E"), Color("FFE082"), 1, 3, 0, 0))
	# No Commander XP system exists yet: do not present invented progress as live data.
	xp.value = 0
	xp.tooltip_text = "Commander progression coming soon"
	commander_label.text = "Lv.%d COMMANDER" % maxi(1, GameManager.get_town_hall_level())
	commander_label.tooltip_text = "Commander level reflects your Town Hall level"
	var season: PanelContainer = get_node("SeasonPill") as PanelContainer
	season.add_theme_stylebox_override("panel", UIManagerScript.create_flat_plate_stylebox(
		Color(0.04, 0.07, 0.12, 0.9), Color("475569"), 1, 5, 12, 5))

func _refresh_gold(amount: int) -> void:
	if level_label:
		level_label.text = _format_currency(amount)

func _refresh_gems(amount: int) -> void:
	var label: Label = get_node("Hand/TopBar/PlayerPlate/PlayerRow/PlayerInfo/CurrencyMiniRow/GemMiniBox/GemMiniLabel") as Label
	label.text = _format_currency(amount)

func _format_currency(amount: int) -> String:
	if amount >= 1000000:
		return "%.1fM" % (amount / 1000000.0)
	if amount >= 10000:
		return "%.1fK" % (amount / 1000.0)
	return str(amount)

## Painted NEMSIS wordmark when available, plain text label otherwise.
func _apply_logo() -> void:
	if logo_art == null:
		return
	var logo_path: String = LOGO_CLEAN_PATH
	if not ResourceLoader.exists(logo_path):
		logo_path = UIManagerScript.UI_LOGO_PATH
	if not ResourceLoader.exists(logo_path):
		logo_art.visible = false
		return
	var tex: Texture2D = load(logo_path) as Texture2D
	if tex == null:
		logo_art.visible = false
		return
	logo_art.texture = tex
	logo_art.visible = true
	logo_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if title_label:
		title_label.visible = false

func _style_text() -> void:
	if title_label:
		var title_px: int = 58 if UIResponsiveScript.is_wide() else 40
		title_label.add_theme_font_size_override("font_size", title_px)
		title_label.add_theme_color_override("font_color", Color("ffd86b"))
		title_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.94))
		title_label.add_theme_constant_override("shadow_offset_x", 3)
		title_label.add_theme_constant_override("shadow_offset_y", 5)
	if subtitle_label:
		subtitle_label.add_theme_color_override("font_color", Color("a9d7ff"))
		subtitle_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		subtitle_label.add_theme_constant_override("shadow_offset_x", 1)
		subtitle_label.add_theme_constant_override("shadow_offset_y", 2)
	if version_label:
		version_label.add_theme_font_size_override("font_size", 13)
		version_label.add_theme_color_override("font_color", Color(0.78, 0.80, 0.90, 0.72))
		version_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
		version_label.add_theme_constant_override("shadow_offset_x", 1)
		version_label.add_theme_constant_override("shadow_offset_y", 1)

## Opacity-only entrance never moves anchored controls during a resize.
func _play_entrance() -> void:
	hand.modulate.a = 0.0
	create_tween().tween_property(hand, "modulate", Color.WHITE, MENU_ENTRANCE_TIME)

# --- responsive layout --------------------------------------------------------

func _layout_for_viewport() -> void:
	var vp: Vector2 = UIResponsiveScript.viewport_size()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var s: float = clampf(minf(vp.x / 1344.0, vp.y / 756.0), 0.65, 1.5)
	var portrait: bool = vp.x < vp.y
	var compact: bool = vp.x < 600.0
	var edge: float = 18.0 * s
	var top_bar: Control = get_node("Hand/TopBar") as Control
	top_bar.offset_top = edge
	top_bar.offset_bottom = edge + 76.0 * s
	var card_w: float = 246.0 * s if not compact else vp.x * 0.53
	player_plate.offset_left = 42.0 * s
	player_plate.offset_right = 42.0 * s + card_w
	player_plate.offset_top = -34.0 * s
	player_plate.offset_bottom = 34.0 * s
	avatar_rect.offset_left = 0
	avatar_rect.offset_right = 78.0 * s
	avatar_rect.offset_top = -39.0 * s
	avatar_rect.offset_bottom = 39.0 * s
	(get_node("Hand/TopBar/PlayerPlate/PlayerRow/AvatarSpacer") as Control).custom_minimum_size.x = 28.0 * s
	commander_label.add_theme_font_size_override("font_size", int(14.0 * s) if not compact else 10)
	level_label.add_theme_font_size_override("font_size", int(12.0 * s))
	var currency_row: HBoxContainer = get_node("Hand/TopBar/PlayerPlate/PlayerRow/PlayerInfo/CurrencyMiniRow") as HBoxContainer
	currency_row.add_theme_constant_override("separation", 6 if compact else 12)
	for box in currency_row.get_children():
		for item in box.get_children():
			if item is Label:
				item.add_theme_font_size_override("font_size", 9 if compact else int(11 * s))
			elif item is TextureRect:
				item.custom_minimum_size = Vector2(12, 12) if compact else Vector2(16, 16) * s
	var row: HBoxContainer = get_node("Hand/TopBar/UtilityRow") as HBoxContainer
	var slot: float = maxf(44, 52.0 * s) if not compact else 44.0
	row.add_theme_constant_override("separation", int(14.0 * s) if not compact else 5)
	var utility_w: float = (228.0 * s) if not compact else 132.0
	row.offset_left = -edge - utility_w
	row.offset_right = -edge
	row.offset_top = -36.0 * s
	row.offset_bottom = 36.0 * s
	for col in row.get_children():
		var btn: Button = col.get_child(0) as Button
		btn.custom_minimum_size = Vector2(slot, slot)
		btn.add_theme_constant_override("icon_max_width", int(slot * 0.66))
		(col.get_child(1) as Label).add_theme_font_size_override("font_size", int(11.0 * s) if not compact else 8)

	# The logo stays in the upper sky band, clear of the referee's crown.
	var logo_w: float = minf(vp.x * 0.39, vp.y * 0.35)
	if portrait:
		logo_w = vp.x * 0.82
	var title_top: float = vp.y * 0.01 if not portrait else 112.0 * s
	title_block.offset_left = -vp.x * 0.46
	title_block.offset_right = vp.x * 0.46
	title_block.offset_top = title_top
	title_block.offset_bottom = title_top + logo_w / 2.12 + 26 * s
	logo_art.custom_minimum_size = Vector2(logo_w, logo_w / 2.12)
	logo_art.size = logo_art.custom_minimum_size
	subtitle_label.add_theme_font_size_override("font_size", int(14 * s) if not compact else 10)
	(get_node("TopScrim") as Control).offset_bottom = vp.y * 0.30
	bottom_scrim.offset_top = -vp.y * 0.36

	# PLAY perches on the dock's top rim. The dock owns three equal-width slots.
	var nav_h: float = maxf(86.0 * s, 44.0 + 38.0 * s)
	var play_h: float = 70.0 * s
	var footer: float = 8.0 * s if not portrait else 58.0
	var dock_w: float = minf(vp.x - 24.0, (610.0 if s < 0.8 else 560.0) * s)
	bottom_rail.offset_bottom = -footer
	bottom_rail.offset_top = -(footer + nav_h + play_h - 8.0 * s)
	nav_strip.offset_left = (vp.x - dock_w) * 0.5
	nav_strip.offset_right = -(vp.x - dock_w) * 0.5
	nav_strip.offset_top = -nav_h
	nav_strip.offset_bottom = 0
	var dock_style: StyleBox = nav_strip.get_theme_stylebox("panel").duplicate() as StyleBox
	dock_style.content_margin_left = 22 * s
	dock_style.content_margin_right = 22 * s
	dock_style.content_margin_top = 26 * s
	dock_style.content_margin_bottom = 12 * s
	nav_strip.add_theme_stylebox_override("panel", dock_style)
	var nav_row: HBoxContainer = get_node("Hand/BottomRail/NavStrip/NavRow") as HBoxContainer
	nav_row.add_theme_constant_override("separation", int(14 * s) if not compact else 5)
	for btn in [campaign_button, arena_button, roster_button]:
		var separation: float = 5.0 if compact else float(int(14 * s))
		btn.custom_minimum_size = Vector2((dock_w - 44 * s - 2 * separation) / 3.0, maxf(44, 40 * s))
		btn.add_theme_font_size_override("font_size", int(17 * s) if not compact else 10)
		btn.add_theme_constant_override("icon_max_width", int(27 * s) if not compact else 16)
		btn.add_theme_constant_override("h_separation", int(6 * s))
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			var plate: StyleBox = btn.get_theme_stylebox(state).duplicate() as StyleBox
			plate.content_margin_left = 12
			plate.content_margin_right = 12
			plate.content_margin_top = 4
			plate.content_margin_bottom = 4
			btn.add_theme_stylebox_override(state, plate)
	var play_w: float = minf(vp.x * 0.72, 300.0 * s)
	play_button.offset_left = -play_w * 0.5
	play_button.offset_right = play_w * 0.5
	play_button.offset_top = 0
	play_button.offset_bottom = play_h
	play_button.add_theme_font_size_override("font_size", int(28 * s))
	var season: Control = get_node("SeasonPill") as Control
	season.offset_left = edge
	season.offset_right = edge + 300 * s
	season.offset_top = -38 * s
	season.offset_bottom = -12 * s
	(get_node("SeasonPill/SeasonLabel") as Label).add_theme_font_size_override("font_size", int(10 * s))
	version_label.add_theme_font_size_override("font_size", int(11 * s))
	version_label.offset_left = -edge - 190 * s
	version_label.offset_right = -edge
	version_label.offset_top = -38 * s
	version_label.offset_bottom = -12 * s
	# On small landscape screens the footer yields its band to touch targets.
	season.visible = vp.x >= 1050 or portrait
	version_label.visible = vp.x >= 1050
	if credits_overlay:
		var credits_panel: Control = credits_overlay.get_node("CenterContainer/PanelContainer") as Control
		credits_panel.custom_minimum_size = Vector2(minf(620, vp.x - 36), minf(360, vp.y - 36))

# --- input --------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if credits_overlay and credits_overlay.visible:
		if event.is_action_pressed("ui_cancel"):
			credits_overlay.visible = false
			get_viewport().set_input_as_handled()
		return
	if _menu_buttons.is_empty():
		return
	if event.is_action_pressed("ui_down") or event.is_action_pressed("ui_focus_next"):
		_move_focus(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_focus_prev"):
		_move_focus(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		var focused: Control = get_viewport().gui_get_focus_owner()
		if focused is Button:
			(focused as Button).pressed.emit()
			get_viewport().set_input_as_handled()

func _move_focus(step: int) -> void:
	_focus_index = wrapi(_focus_index + step, 0, _menu_buttons.size())
	var target: Button = _menu_buttons[_focus_index]
	if is_instance_valid(target):
		target.grab_focus()

# --- actions ------------------------------------------------------------------

func _on_play_pressed() -> void:
	if _is_starting:
		return
	_is_starting = true
	if play_button:
		play_button.disabled = true
	play_requested.emit()
	# Let the click read before the scene swaps.
	await get_tree().create_timer(0.12).timeout
	var main_node: Node = get_node_or_null("/root/Main")
	if main_node and main_node.has_method("go_to_base"):
		main_node.go_to_base()

## Destinations all leave through the world map, which is the game's hub: it is
## the only scene that owns the ShopUI/RosterUI overlays, so opening a panel from
## the menu means "go to the hub, then raise the panel". The requested panel is
## carried across in a static hand-off because the hub scene does not exist yet.
func _on_campaign_pressed() -> void:
	_enter_world_map("")

func _on_roster_pressed() -> void:
	_enter_world_map("roster")

func _enter_world_map(panel: String) -> void:
	if _is_starting:
		return
	_is_starting = true
	for b in _menu_buttons:
		if is_instance_valid(b):
			b.disabled = true
	pending_panel = panel
	play_requested.emit()
	await get_tree().create_timer(0.12).timeout
	var main_node: Node = get_node_or_null("/root/Main")
	if main_node and main_node.has_method("go_to_base"):
		main_node.go_to_base()
	else:
		pending_panel = ""

func _on_settings_pressed() -> void:
	if _settings_layer and is_instance_valid(_settings_layer):
		return
	if not ResourceLoader.exists(SETTINGS_SCENE_PATH):
		return
	var scene: PackedScene = load(SETTINGS_SCENE_PATH) as PackedScene
	if scene:
		_settings_layer = scene.instantiate()
		add_child(_settings_layer)
		if _settings_layer.has_signal("closed"):
			_settings_layer.closed.connect(func(): _settings_layer = null)

func _on_credits_pressed() -> void:
	if credits_overlay:
		credits_overlay.visible = true

func _on_quit_pressed() -> void:
	ConfirmDialogScript.prompt(self, "Are you sure you want to quit Nemsis?", func():
		if SaveManager:
			SaveManager.save_game()
		get_tree().quit()
	)

func _on_settings_changed() -> void:
	var fx_on: bool = SettingsManager.menu_fx if SettingsManager else true
	if embers:
		embers.visible = fx_on
		embers.process_mode = Node.PROCESS_MODE_INHERIT if fx_on else Node.PROCESS_MODE_DISABLED
