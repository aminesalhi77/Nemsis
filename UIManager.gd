extends CanvasLayer

const FANTASY_THEME_PATH: String = "res://Assets/UI/FantasyTheme.tres"
const GAME_FONT_BOLD_PATH: String = "res://Assets/UI/Fonts/GameFont_Bold.ttf"
const SETTINGS_SCENE_PATH: String = "res://Scenes/UI/SettingsMenu.tscn"
const LEADERBOARD_SCENE_PATH: String = "res://Scenes/UI/LeaderboardUI.tscn"
const BLACK_KEY_SHADER_PATH: String = "res://Scripts/Shaders/BlackKeyAlpha.gdshader"
const TUTORIAL_ARROW_PATH: String = "res://Assets/UI/tutorial_arrow.png"
const MAILBOX_TEX_PATH: String = "res://Assets/UI/mailbox.png"
const MAILBOX_BADGE_TEX_PATH: String = "res://Assets/UI/mailbox_badge.png"

# Cosmic-crystal & Chamfered Slate-Gold UI Kit (with graceful StyleBoxFlat fallbacks).
const THEME_DIR: String = "res://Assets/UI/Theme"
const UI_PANEL_BG_PATH: String = "res://Assets/UI/Theme/UI_Panel_Clean.png"
const UI_PANEL_CHAMFER_PATH: String = "res://Assets/UI/Theme/UI_Panel_Chamfer.png"
const UI_CLOSE_X_PATH: String = "res://Assets/UI/Theme/UI_CloseX_Clean.png"
const UI_CLOSE_RED_SQUARE_PATH: String = "res://Assets/UI/Theme/UI_Close_Red_Square.png"
const UI_CARD_FRAME_PATH: String = "res://Assets/UI/Theme/UI_Card_Clean.png"
const UI_BUTTON_FRAME_PATH: String = "res://Assets/UI/Theme/UI_Button_Clean.png"
const UI_CHAMFER_BTN_DARK_PATH: String = "res://Assets/UI/Theme/UI_Chamfer_Btn_Dark.png"
## Gold hero CTA plates (hexagonal diamond-tipped hero plaque + classic gold pill).
const UI_HERO_PLAY_GOLD_PATH: String = "res://Assets/UI/Theme/UI_Hero_Play_Gold.png"
const UI_BUTTON_GOLD_PATH: String = "res://Assets/UI/Theme/UI_Button_Gold_Pill.png"
const UI_MENU_DOCK_BG_PATH: String = "res://Assets/UI/Theme/UI_Menu_Dock_BG.png"
const UI_SQUARE_SLOT_PATH: String = "res://Assets/UI/Theme/UI_Square_Slot.png"
const UI_COMMANDER_MEDALLION_PATH: String = "res://Assets/UI/Theme/Commander_Avatar_Medallion.png"
const UI_BAR_FRAME_PATH: String = "res://Assets/UI/Theme/UI_Strip_Clean.png"
const UI_LOGO_PATH: String = "res://Assets/UI/Theme/NEMSIS_Logo.png"
const UI_LOGO_WINGED_PATH: String = "res://Assets/UI/Theme/NEMSIS_Logo_Winged.png"
const CODEX_BG_PATH: String = "res://Assets/UI/Theme/MutantCodex_BG.png"
const ROSTER_BG_PATH: String = "res://Assets/UI/Theme/Roster_BG.png"
const LOADING_BG_PATH: String = "res://Assets/UI/Theme/Loading_BG.png"
const UI_HP_BAR_BG_PATH: String = "res://Assets/UI/UI_HP_Bar_BG.png"
const UI_HP_BAR_FILL_PATH: String = "res://Assets/UI/UI_HP_Bar_Fill.png"
const UI_MANA_BAR_BG_PATH: String = "res://Assets/UI/UI_Mana_Bar_BG.png"
const UI_MANA_BAR_FILL_PATH: String = "res://Assets/UI/UI_Mana_Bar_Fill.png"
# HUD skin (generated to match the reference layout). Deliberately restrained:
# navy fill, thin gold rim, no filigree. Every helper below falls back to the
# plain StyleBoxFlat look when a texture is absent, so the game always runs.
const UI_TOPBAR_BG_PATH: String = "res://Assets/UI/Theme/UI_TopBar_BG.png"
const UI_BOTTOMNAV_BG_PATH: String = "res://Assets/UI/Theme/UI_BottomNav_BG.png"
const UI_BTN_STRIKE_PATH: String = "res://Assets/UI/Theme/UI_Button_Strike.png"
const UI_BTN_SPECIAL_PATH: String = "res://Assets/UI/Theme/UI_Button_Special.png"
const UI_PANEL_SIDE_PATH: String = "res://Assets/UI/Theme/UI_Panel_Side.png"
const UI_PORTRAIT_FRAME_PATH: String = "res://Assets/UI/Theme/UI_Portrait_Frame.png"

# Palette constants matching the premium slate-navy + burnished-gold + cyan reference kit.
const PALETTE_SLATE_DEEP := Color("111827")
const PALETTE_SLATE_BG := Color("182235")
const PALETTE_SLATE_HOVER := Color("23324D")
const PALETTE_SLATE_PRESSED := Color("101726")
const PALETTE_GOLD_BORDER := Color("D9A84E")
const PALETTE_GOLD_BRIGHT := Color("FFE082")
const PALETTE_GOLD_DEEP := Color("9E6F1E")
const PALETTE_CYAN_ACCENT := Color("38E8FF")
const PALETTE_CREAM_TEXT := Color("F7EED7")
const PALETTE_MUTED_TEXT := Color("94A8C6")

# 9-slice insets in TEXTURE pixels, measured off each generated asset's gold rim by
# Scripts/tools/measure_ui_rims.py -- not eyeballed. Two hard constraints, both
# checked by that script: the inset must clear the drawn rim (or the border gets
# stretched into the middle) and 2*inset must stay under the on-screen size (or the
# stretchable middle collapses to nothing).
const INSET_TOPBAR_X: float = 24.0
const INSET_TOPBAR_Y: float = 10.0
const INSET_NAV_X: float = 29.0
const INSET_NAV_Y: float = 14.0
const INSET_ACTION_X: float = 21.0
const INSET_ACTION_Y: float = 14.0
const INSET_CARD_X: float = 17.0
const INSET_CARD_Y: float = 13.0
const INSET_PORTRAIT: float = 20.0
const INSET_BTN_X: float = 25.0
const INSET_BTN_Y: float = 22.0
static var _scaled_tex_cache: Dictionary = {}
static var _cached_bold_font: Font = null

## Loads the licensed, bundled bold sans-serif once for consistent mobile typography.
static func get_game_font() -> Font:
	if _cached_bold_font != null:
		return _cached_bold_font
	if ResourceLoader.exists(GAME_FONT_BOLD_PATH):
		var loaded: Font = load(GAME_FONT_BOLD_PATH) as Font
		if loaded != null:
			_cached_bold_font = loaded
			return _cached_bold_font
	var sys := SystemFont.new()
	sys.font_names = PackedStringArray(["DejaVu Sans", "Liberation Sans", "Noto Sans", "Arial", "sans-serif"])
	sys.font_weight = 700
	_cached_bold_font = sys
	return _cached_bold_font

## Builds a crisp, high-contrast StyleBoxFlat matching the slate-navy + 2px gold/cyan
## beveled aesthetic of the UI reference kit, with generous >=12px horizontal padding.
static func create_flat_plate_stylebox(
	bg: Color = PALETTE_SLATE_BG,
	border: Color = PALETTE_GOLD_BORDER,
	border_px: int = 2,
	radius: int = 6,
	pad_h: float = 14.0,
	pad_v: float = 10.0,
	corner_detail: int = 1
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_px)
	sb.set_corner_radius_all(radius)
	# corner_detail = 1 turns rounded corners into crisp 45-degree octagonal chamfers!
	sb.corner_detail = corner_detail
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.52)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(0, 2)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb

## Downsamples oversized button plates once at runtime so Godot's unscaled 9-slice
## corner margins stay proportional to actual on-screen button heights (44-80px)
## instead of pinching curved caps into almond shapes.
static func _load_scaled_ui_tex(path: String, target_h: int) -> Texture2D:
	var key: String = "%s@%d" % [path, target_h]
	if _scaled_tex_cache.has(key):
		return _scaled_tex_cache[key] as Texture2D
	if not ResourceLoader.exists(path):
		return null
	var base: Texture2D = load(path) as Texture2D
	if base == null:
		return null
	var img: Image = base.get_image()
	if img == null or img.is_empty() or img.get_height() <= target_h:
		_scaled_tex_cache[key] = base
		return base
	var copy_img: Image = img.duplicate() as Image
	if copy_img.is_compressed():
		copy_img.decompress()
	var target_w: int = maxi(1, int(roundf(float(copy_img.get_width()) * float(target_h) / float(copy_img.get_height()))))
	copy_img.resize(target_w, target_h, Image.INTERPOLATE_LANCZOS)
	var scaled_tex: ImageTexture = ImageTexture.create_from_image(copy_img)
	_scaled_tex_cache[key] = scaled_tex
	return scaled_tex

const ICON_EXIT_PATH: String = "res://Assets/UI/Icons/Icon_Exit.png"
const ICON_STRIKE_PATH: String = "res://Assets/UI/Icons/Icon_Strike.png"
const ICON_SPECIAL_PATH: String = "res://Assets/UI/Icons/Icon_Special.png"
const ICON_SPEED_PATH: String = "res://Assets/UI/Icons/Icon_Speed.png"
const ICON_AUTO_PATH: String = "res://Assets/UI/Icons/Icon_Auto.png"

@onready var building_manager: BuildingManager = get_parent().get_node_or_null("BuildingManager") as BuildingManager

var game_data: Dictionary = {}
var ui_theme: Theme
var fantasy_theme: Theme

# Unified Top HUD Bar
var top_hud_bar: PanelContainer
var commander_label: Label
var commander_level_label: Label
var gold_pill: PanelContainer
var gold_label: Label
var gems_label: Label
var day_clock_label: Label
var builders_label: Label
var style_label: Label
var league_label: Label
var settings_gear_button: Button
var faction_button: Button
var mailbox_icon_rect: TextureRect
var mailbox_popup: PanelContainer
var mailbox_list_vbox: VBoxContainer
var tutorial_arrow_rect: TextureRect
var tutorial_hint_label: Label
var _tutorial_bob_time: float = 0.0
var attack_menu_popup: PanelContainer
var pvp_scout_banner: PanelContainer
var pvp_scout_label: Label
var _current_pvp_rival_name: String = ""
var _black_key_mat: ShaderMaterial

# Quest Tracker
## The card itself is a member (not a local in _setup_quest_tracker_hud) because
## _apply_hud_anchors() re-anchors it on every viewport change.
var quest_card: PanelContainer
var quest_title_label: Label
var quest_progress_label: Label

# Standardized Bottom Navigation Bar + Auto-Hide Support
var bottom_nav_panel: PanelContainer
var _corner_menu_button: Button
var _corner_shop_button: Button
var _corner_arena_button: Button
var _corner_menu_panel: PanelContainer
var _fire_transition: Control
var _battle_ambient_fx: Control
var _battle_transition_active := false
var _battle_transition_tween: Tween
var _bottom_fade_tween: Tween
var _build_pulse: Tween
var _placement_cancel_button: Button
var _placement_spacing_label: Label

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
	fantasy_theme = ui_theme
	if ResourceLoader.exists(BLACK_KEY_SHADER_PATH):
		var shd: Shader = load(BLACK_KEY_SHADER_PATH) as Shader
		if shd:
			_black_key_mat = ShaderMaterial.new()
			_black_key_mat.shader = shd

	_setup_unified_top_hud()
	_setup_left_action_stack()
	_setup_quest_tracker_hud()
	_ensure_sub_modals()
	_setup_world_bottom_nav()
	_setup_placement_cancel()
	_setup_tutorial_arrow()
	_setup_mailbox_popup()
	_setup_attack_and_pvp_ui()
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
	GameManager.buildings_updated.connect(_refresh_tutorial_arrow_state)
	GameManager.buildings_updated.connect(_update_build_pulse)
	GameManager.faction_changed.connect(_on_faction_changed)
	GameManager.mailbox_updated.connect(_refresh_mailbox_badge)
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
	_on_faction_changed(GameManager.selected_faction)
	_refresh_commander_profile()
	_refresh_mailbox_badge()
	_refresh_tutorial_arrow_state()
	_update_build_pulse()
	_refresh_day_clock()

	apply_responsive_hud()
	get_viewport().size_changed.connect(apply_responsive_hud)
	if SaveManager and SaveManager._save_recovery_blocked:
		_show_save_recovery_warning.call_deferred()

func _show_save_recovery_warning() -> void:
	if not is_inside_tree() or not SaveManager or not SaveManager._save_recovery_blocked:
		return
	var warning := AcceptDialog.new()
	warning.title = "Save recovery required"
	warning.dialog_text = "Existing save files could not be read. Saving is disabled to protect them. Do not continue playing until the files have been backed up and recovered."
	warning.confirmed.connect(warning.queue_free)
	add_child(warning)
	warning.popup_centered()

func _process(delta: float) -> void:
	elapsed_day_seconds += delta
	@warning_ignore("narrowing_conversion")
	var new_day: int = 1 + int(floor(elapsed_day_seconds / DAY_DURATION_SEC))
	if new_day != current_day_number:
		current_day_number = new_day
	_refresh_day_clock()
	_animate_tutorial_arrow(delta)

	var vp_now: Vector2 = get_viewport().get_visible_rect().size
	if vp_now != _last_viewport and vp_now.x > 0.0 and vp_now.y > 0.0:
		apply_responsive_hud()

## Commander name / Town Hall level shown in the top-left profile block. Level is
## the real town hall level: there is no separate player-level stat to invent.
func _refresh_commander_profile() -> void:
	if commander_label != null and is_instance_valid(commander_label):
		commander_label.text = "COMMANDER"
	if commander_level_label != null and is_instance_valid(commander_level_label):
		var th: int = 1
		if GameManager.has_method("get_town_hall_level"):
			th = maxi(1, int(GameManager.get_town_hall_level()))
		commander_level_label.text = "Town Hall Lv.%d" % th

func _build_commander_portrait_texture() -> Texture2D:
	return MutantRig.portrait()

func _refresh_day_clock() -> void:
	if not day_clock_label:
		return
	var cycle_frac: float = fmod(elapsed_day_seconds, DAY_DURATION_SEC) / DAY_DURATION_SEC
	var hour_24: int = (6 + int(floor(cycle_frac * 24.0))) % 24
	var minute_60: int = int(floor(fmod(cycle_frac * 1440.0, 60.0)))
	var phase: String = "Dawn" if hour_24 < 10 else ("Sun" if hour_24 < 18 else ("Dusk" if hour_24 < 21 else "Night"))
	day_clock_label.text = "Day %d • %02d:%02d (%s)" % [current_day_number, hour_24, minute_60, phase]

func _ensure_sub_modals() -> void:
	if not has_node("BuildingInfoPanel") and ResourceLoader.exists("res://BuildingInfoPanel.tscn"):
		var bip_scene: PackedScene = load("res://BuildingInfoPanel.tscn") as PackedScene
		if bip_scene:
			var bip: BuildingInfoPanel = bip_scene.instantiate() as BuildingInfoPanel
			bip.building_manager = building_manager
			add_child(bip)

	var parent_map: Node = get_parent()
	if not parent_map:
		return

	if not parent_map.has_node("DNASplicerUI") and ResourceLoader.exists("res://Scenes/UI/DNASplicerUI.tscn"):
		var splicer_scene: PackedScene = load("res://Scenes/UI/DNASplicerUI.tscn") as PackedScene
		if splicer_scene:
			parent_map.add_child.call_deferred(splicer_scene.instantiate())

	if not parent_map.has_node("RosterUI") and ResourceLoader.exists("res://Scenes/UI/RosterUI.tscn"):
		var roster_scene: PackedScene = load("res://Scenes/UI/RosterUI.tscn") as PackedScene
		if roster_scene:
			parent_map.add_child.call_deferred(roster_scene.instantiate())

	if not parent_map.has_node("AchievementsUI") and ResourceLoader.exists("res://Scenes/UI/AchievementsUI.tscn"):
		var ach_scene: PackedScene = load("res://Scenes/UI/AchievementsUI.tscn") as PackedScene
		if ach_scene:
			parent_map.add_child.call_deferred(ach_scene.instantiate())

	if not parent_map.has_node("DailyLoginUI") and ResourceLoader.exists("res://Scenes/UI/DailyLoginUI.tscn"):
		var dl_scene: PackedScene = load("res://Scenes/UI/DailyLoginUI.tscn") as PackedScene
		if dl_scene:
			parent_map.add_child.call_deferred(dl_scene.instantiate())

	if not parent_map.has_node("LeaderboardUI") and ResourceLoader.exists(LEADERBOARD_SCENE_PATH):
		var lb_scene: PackedScene = load(LEADERBOARD_SCENE_PATH) as PackedScene
		if lb_scene:
			parent_map.add_child.call_deferred(lb_scene.instantiate())

static func create_panel_stylebox(
	content_h: float = 20.0,
	content_v: float = 16.0,
	modulate: Color = Color.WHITE
) -> StyleBox:
	if ResourceLoader.exists(UI_PANEL_CHAMFER_PATH):
		var ctex: Texture2D = _load_scaled_ui_tex(UI_PANEL_CHAMFER_PATH, 256)
		if ctex:
			var sbt := StyleBoxTexture.new()
			sbt.texture = ctex
			sbt.texture_margin_left = 24.0
			sbt.texture_margin_top = 24.0
			sbt.texture_margin_right = 24.0
			sbt.texture_margin_bottom = 24.0
			sbt.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
			sbt.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
			sbt.content_margin_left = maxf(16.0, content_h)
			sbt.content_margin_right = maxf(16.0, content_h)
			sbt.content_margin_top = maxf(14.0, content_v)
			sbt.content_margin_bottom = maxf(14.0, content_v)
			sbt.modulate_color = modulate
			return sbt
	if ResourceLoader.exists(UI_PANEL_BG_PATH):
		var tex: Texture2D = load(UI_PANEL_BG_PATH) as Texture2D
		if tex:
			var sbt := StyleBoxTexture.new()
			sbt.texture = tex
			var corner: float = minf(tex.get_width(), tex.get_height()) * 0.095
			sbt.texture_margin_left = corner
			sbt.texture_margin_top = corner
			sbt.texture_margin_right = corner
			sbt.texture_margin_bottom = corner
			sbt.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
			sbt.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
			sbt.content_margin_left = maxf(22.0, content_h)
			sbt.content_margin_right = maxf(22.0, content_h)
			sbt.content_margin_top = maxf(20.0, content_v)
			sbt.content_margin_bottom = maxf(20.0, content_v)
			sbt.modulate_color = modulate
			return sbt

	var panel_sb: StyleBoxFlat = create_flat_plate_stylebox(
		PALETTE_SLATE_DEEP * modulate,
		PALETTE_GOLD_BORDER,
		2,
		8,
		maxf(14.0, content_h),
		maxf(14.0, content_v),
		1
	)
	return panel_sb

## 9-slice skin built from one of the generated HUD textures.
##
## Insets are in TEXTURE pixels and must clear the drawn gold rim, otherwise the
## border gets squashed into the stretched middle. The constants below were
## measured off each asset with Scripts/tools/measure_ui_rims.py -- they are not
## eyeballed guesses. Returns null when the art is missing, so callers keep their
## flat fallback and the game still runs.
static func create_texture_stylebox(
	path: String,
	inset_x: float,
	inset_y: float,
	content_h: float = 12.0,
	content_v: float = 6.0,
	modulate: Color = Color.WHITE
) -> StyleBox:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = load(path) as Texture2D
	if tex == null:
		return null
	var sbt := StyleBoxTexture.new()
	sbt.texture = tex
	sbt.texture_margin_left = inset_x
	sbt.texture_margin_right = inset_x
	sbt.texture_margin_top = inset_y
	sbt.texture_margin_bottom = inset_y
	sbt.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sbt.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sbt.content_margin_left = content_h
	sbt.content_margin_right = content_h
	sbt.content_margin_top = content_v
	sbt.content_margin_bottom = content_v
	sbt.modulate_color = modulate
	return sbt

## Wide gold-rimmed HUD strip (top bar). Texture 1024x235.
static func create_bar_stylebox(path: String, modulate: Color = Color.WHITE) -> StyleBox:
	return create_texture_stylebox(path, INSET_TOPBAR_X, INSET_TOPBAR_Y, 14.0, 2.0, modulate)

## Taller bottom navigation strip. Texture 1024x247.
static func create_nav_stylebox(modulate: Color = Color.WHITE) -> StyleBox:
	return create_texture_stylebox(UI_BOTTOMNAV_BG_PATH, INSET_NAV_X, INSET_NAV_Y, 14.0, 4.0, modulate)

## Flat dark card behind the combat HP rows. Texture 512x183.
static func create_side_panel_stylebox(modulate: Color = Color.WHITE) -> StyleBox:
	var sbt: StyleBox = create_texture_stylebox(UI_PANEL_SIDE_PATH, INSET_CARD_X, INSET_CARD_Y, 8.0, 6.0, modulate)
	if sbt != null:
		return sbt
	var flat := StyleBoxFlat.new()
	flat.bg_color = Color(0.06, 0.09, 0.16, 0.92) * modulate
	flat.border_color = Color("c9a227")
	flat.set_border_width_all(1)
	flat.set_corner_radius_all(10)
	flat.content_margin_left = 8.0
	flat.content_margin_right = 8.0
	flat.content_margin_top = 6.0
	flat.content_margin_bottom = 6.0
	return flat

## Gold square portrait frame. Texture 192x192.
## 3px content padding reserves the gold bevel rim around child TextureRects so
## portraits sit inside the frame cleanly instead of covering the gold border.
static func create_portrait_frame_stylebox() -> StyleBox:
	return create_texture_stylebox(UI_PORTRAIT_FRAME_PATH, INSET_PORTRAIT, INSET_PORTRAIT, 3.0, 3.0)

## One of the two big combat action buttons (gold STRIKE / cyan SPECIAL).
## Textures 512x221 and 512x235 downsampled to 64px height so 9-slice caps stay crisp.
static func create_action_button_stylebox(path: String, modulate: Color = Color.WHITE) -> StyleBox:
	var tex: Texture2D = _load_scaled_ui_tex(path, 64)
	if tex == null:
		return create_texture_stylebox(path, INSET_ACTION_X, INSET_ACTION_Y, 14.0, 4.0, modulate)
	var sbt := StyleBoxTexture.new()
	sbt.texture = tex
	sbt.texture_margin_left = INSET_ACTION_X
	sbt.texture_margin_right = INSET_ACTION_X
	sbt.texture_margin_top = INSET_ACTION_Y
	sbt.texture_margin_bottom = INSET_ACTION_Y
	sbt.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sbt.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sbt.content_margin_left = 14.0
	sbt.content_margin_right = 14.0
	sbt.content_margin_top = 4.0
	sbt.content_margin_bottom = 4.0
	sbt.modulate_color = modulate
	return sbt


static func style_close_button(btn: Button, btn_size: Vector2 = Vector2(42, 42), label_text: String = "") -> void:
	if not btn:
		return
	btn.custom_minimum_size = btn_size
	var close_path: String = UI_CLOSE_RED_SQUARE_PATH if ResourceLoader.exists(UI_CLOSE_RED_SQUARE_PATH) else UI_CLOSE_X_PATH
	if ResourceLoader.exists(close_path):
		var x_tex: Texture2D = load(close_path) as Texture2D
		if x_tex:
			btn.icon = x_tex
			btn.expand_icon = true
			if label_text.is_empty():
				btn.text = ""
				btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
				var empty_sb := StyleBoxEmpty.new()
				empty_sb.content_margin_left = 2.0
				empty_sb.content_margin_right = 2.0
				empty_sb.content_margin_top = 2.0
				empty_sb.content_margin_bottom = 2.0
				for st in ["normal", "hover", "pressed", "focus", "disabled"]:
					btn.add_theme_stylebox_override(st, empty_sb)
			else:
				btn.text = " " + label_text
				btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
			return
	btn.text = "X" if label_text.is_empty() else label_text

static func style_button_icon(btn: Button, icon_path: String) -> void:
	if not btn or not ResourceLoader.exists(icon_path):
		return
	var tex: Texture2D = load(icon_path) as Texture2D
	if tex:
		btn.icon = tex
		btn.expand_icon = true

## Chamfered slate-navy + burnished-gold 9-slice button skin matching `ref_ui_kit_and_icons.png`.
static func style_themed_button(btn: Button) -> void:
	if not btn:
		return
	var use_chamfer: bool = ResourceLoader.exists(UI_CHAMFER_BTN_DARK_PATH)
	var path: String = UI_CHAMFER_BTN_DARK_PATH if use_chamfer else UI_BUTTON_FRAME_PATH
	if not ResourceLoader.exists(path):
		return
	var tex: Texture2D = _load_scaled_ui_tex(path, 56)
	if tex == null:
		return
	var mx: float = 14.0 if use_chamfer else INSET_BTN_X
	var my: float = 12.0 if use_chamfer else INSET_BTN_Y
	var states: Dictionary = {
		"normal": Color.WHITE,
		"hover": Color(1.14, 1.12, 1.04, 1.0),
		"pressed": Color(0.80, 0.78, 0.74, 1.0),
		"focus": Color(1.10, 1.08, 1.02, 1.0),
		"disabled": Color(0.52, 0.54, 0.60, 0.90),
	}
	for state_name in states.keys():
		var sbt := StyleBoxTexture.new()
		sbt.texture = tex
		sbt.texture_margin_left = mx
		sbt.texture_margin_right = mx
		sbt.texture_margin_top = my
		sbt.texture_margin_bottom = my
		sbt.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		sbt.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		sbt.modulate_color = states[state_name]
		sbt.content_margin_left = 18.0
		sbt.content_margin_right = 18.0
		sbt.content_margin_top = 8.0
		sbt.content_margin_bottom = 8.0
		btn.add_theme_stylebox_override(state_name, sbt)
	btn.add_theme_color_override("font_color", PALETTE_CREAM_TEXT)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color("D9C9A3"))
	btn.add_theme_color_override("font_disabled_color", Color(0.62, 0.66, 0.74, 0.85))
	btn.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.10, 0.95))
	btn.add_theme_constant_override("outline_size", 3)

## Hexagonal cyan-gemmed gold hero plaque (`UI_Hero_Play_Gold.png`) for the primary
## CTA on a screen (Main Menu PLAY), falling back to `UI_Button_Gold_Pill.png`.
static func style_gold_button(btn: Button) -> void:
	if not btn:
		return
	var use_hero: bool = ResourceLoader.exists(UI_HERO_PLAY_GOLD_PATH)
	var path: String = UI_HERO_PLAY_GOLD_PATH if use_hero else UI_BUTTON_GOLD_PATH
	if not ResourceLoader.exists(path):
		return
	var tex: Texture2D = _load_scaled_ui_tex(path, 84 if use_hero else 80)
	if tex == null:
		return
	var states: Dictionary = {
		"normal": Color.WHITE,
		"hover": Color(1.10, 1.08, 0.98, 1.0),
		"pressed": Color(0.86, 0.82, 0.74, 1.0),
		"focus": Color(1.06, 1.04, 0.96, 1.0),
		"disabled": Color(0.56, 0.54, 0.50, 0.95),
	}
	# For the hero plate scaled to 212x84, measured 44px tips and 14px rims
	# preserve the silhouette without oversize source-pixel corners.
	var corner_x: float = 44.0 if use_hero else 18.0
	var corner_y: float = 14.0 if use_hero else 18.0
	for state_name in states.keys():
		var sbt := StyleBoxTexture.new()
		sbt.texture = tex
		sbt.texture_margin_left = corner_x
		sbt.texture_margin_right = corner_x
		sbt.texture_margin_top = corner_y
		sbt.texture_margin_bottom = corner_y
		sbt.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		sbt.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		sbt.modulate_color = states[state_name]
		sbt.content_margin_left = 34.0 if use_hero else 22.0
		sbt.content_margin_right = 34.0 if use_hero else 22.0
		sbt.content_margin_top = 8.0
		sbt.content_margin_bottom = 8.0
		btn.add_theme_stylebox_override(state_name, sbt)
	# Crisp white uppercase label with a deep bronze-black outline & shadow, matching Reference 3!
	btn.add_theme_color_override("font_color", Color("FFFDF5"))
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color("FFE8A3"))
	btn.add_theme_color_override("font_focus_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", Color(0.75, 0.72, 0.65, 0.75))
	btn.add_theme_color_override("font_outline_color", Color(0.18, 0.10, 0.02, 0.98))
	btn.add_theme_constant_override("outline_size", 5)

## Square chamfered icon-slot button (`UI_Square_Slot.png`) for top-bar utility
## icons (Settings, Credits, Quit) with crisp 45-degree gold bevels.
static func style_square_icon_button(btn: Button, icon_path: String = "") -> void:
	if not btn:
		return
	if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
		btn.icon = load(icon_path) as Texture2D
		btn.expand_icon = true
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if ResourceLoader.exists(UI_SQUARE_SLOT_PATH):
		var tex: Texture2D = _load_scaled_ui_tex(UI_SQUARE_SLOT_PATH, 64)
		if tex:
			var mods: Dictionary = {
				"normal": Color.WHITE,
				"hover": Color(1.15, 1.12, 1.02, 1.0),
				"pressed": Color(0.80, 0.78, 0.74, 1.0),
				"focus": Color(1.10, 1.08, 1.0, 1.0),
				"disabled": Color(0.55, 0.55, 0.62, 0.85),
			}
			for st in mods.keys():
				var sbt := StyleBoxTexture.new()
				sbt.texture = tex
				sbt.texture_margin_left = 10.0
				sbt.texture_margin_right = 10.0
				sbt.texture_margin_top = 10.0
				sbt.texture_margin_bottom = 10.0
				sbt.modulate_color = mods[st]
				sbt.content_margin_left = 9.0
				sbt.content_margin_right = 9.0
				sbt.content_margin_top = 9.0
				sbt.content_margin_bottom = 9.0
				btn.add_theme_stylebox_override(st, sbt)
			return
	style_small_chrome_button(btn)

## Stepped architectural bottom dock plate (`UI_Menu_Dock_BG.png`) for MainMenu.
static func create_menu_dock_stylebox(modulate: Color = Color.WHITE) -> StyleBox:
	if ResourceLoader.exists(UI_MENU_DOCK_BG_PATH):
		var tex: Texture2D = _load_scaled_ui_tex(UI_MENU_DOCK_BG_PATH, 96)
		if tex:
			var sbt := StyleBoxTexture.new()
			sbt.texture = tex
			sbt.texture_margin_left = 54.0
			sbt.texture_margin_right = 54.0
			sbt.texture_margin_top = 45.0
			sbt.texture_margin_bottom = 16.0
			sbt.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
			sbt.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
			sbt.content_margin_left = 26.0
			sbt.content_margin_right = 26.0
			sbt.content_margin_top = 10.0
			sbt.content_margin_bottom = 8.0
			sbt.modulate_color = modulate
			return sbt
	return create_nav_stylebox(modulate)

## Small chrome button (top-bar utility cluster). Uses crisp 2px chamfered gold-on-slate
## StyleBoxFlat with >=12px horizontal padding.
static func style_small_chrome_button(btn: Button) -> void:
	if not btn:
		return
	var bg_states: Dictionary = {
		"normal": Color(0.094, 0.133, 0.208, 0.95),
		"hover": Color(0.145, 0.204, 0.314, 0.98),
		"pressed": Color(0.063, 0.090, 0.149, 0.98),
		"focus": Color(0.145, 0.204, 0.314, 0.98),
		"disabled": Color(0.063, 0.082, 0.125, 0.72),
	}
	var border_states: Dictionary = {
		"normal": PALETTE_GOLD_BORDER,
		"hover": PALETTE_GOLD_BRIGHT,
		"pressed": PALETTE_GOLD_DEEP,
		"focus": PALETTE_CYAN_ACCENT,
		"disabled": Color("475569"),
	}
	for state_name in bg_states.keys():
		var sb: StyleBoxFlat = create_flat_plate_stylebox(
			bg_states[state_name],
			border_states[state_name],
			2,
			6,
			12.0,
			6.0,
			1
		)
		btn.add_theme_stylebox_override(state_name, sb)
	btn.add_theme_color_override("font_color", PALETTE_CREAM_TEXT)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color("D9C9A3"))
	btn.add_theme_color_override("font_disabled_color", Color(0.62, 0.66, 0.74, 0.85))
	btn.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.09, 0.95))
	btn.add_theme_constant_override("outline_size", 2)

## Thin ornamental frame (the ornate panel art sliced down to a bar). Returns null
## when the art is missing so callers can fall back to a flat stylebox.
static func create_frame_stylebox(
	modulate: Color = Color.WHITE,
	content_h: float = 12.0,
	content_v: float = 6.0
) -> StyleBox:
	# Prefer the wide frame art (long horizontal band) for HUD strips; the square
	# panel only works at panel-ish proportions.
	var path: String = UI_BAR_FRAME_PATH if ResourceLoader.exists(UI_BAR_FRAME_PATH) else UI_PANEL_BG_PATH
	if not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = load(path) as Texture2D
	if tex == null:
		return null
	var sbt := StyleBoxTexture.new()
	sbt.texture = tex
	# Bars are wide and short: the slice corner has to stay small relative to the
	# height or the top/bottom ornaments overlap and the bar collapses.
	var edge_x: float = tex.get_width() * 0.10
	var edge_y: float = tex.get_height() * 0.42
	sbt.texture_margin_left = edge_x
	sbt.texture_margin_right = edge_x
	sbt.texture_margin_top = edge_y
	sbt.texture_margin_bottom = edge_y
	sbt.content_margin_left = content_h
	sbt.content_margin_right = content_h
	sbt.content_margin_top = content_v
	sbt.content_margin_bottom = content_v
	sbt.modulate_color = modulate
	return sbt

## Card frame for roster/codex slots (returns null when art is missing).
static func create_card_stylebox(modulate: Color = Color.WHITE) -> StyleBox:
	if not ResourceLoader.exists(UI_CARD_FRAME_PATH):
		return create_panel_stylebox(10.0, 10.0, modulate)
	var tex: Texture2D = load(UI_CARD_FRAME_PATH) as Texture2D
	if tex == null:
		return create_panel_stylebox(10.0, 10.0, modulate)
	var sbt := StyleBoxTexture.new()
	sbt.texture = tex
	var corner: float = tex.get_width() * 0.10
	sbt.texture_margin_left = corner
	sbt.texture_margin_right = corner
	sbt.texture_margin_top = corner
	sbt.texture_margin_bottom = corner
	sbt.content_margin_left = 12.0
	sbt.content_margin_right = 12.0
	sbt.content_margin_top = 12.0
	sbt.content_margin_bottom = 12.0
	sbt.modulate_color = modulate
	return sbt

static func create_texture_progress_bar(
	bg_path: String,
	fill_path: String,
	min_size: Vector2,
	max_val: float = 100.0,
	cur_val: float = 100.0
) -> TextureProgressBar:
	var bar := TextureProgressBar.new()
	bar.nine_patch_stretch = true
	bar.stretch_margin_left = 8
	bar.stretch_margin_right = 8
	bar.stretch_margin_top = 6
	bar.stretch_margin_bottom = 6
	if ResourceLoader.exists(bg_path):
		bar.texture_under = load(bg_path) as Texture2D
	if ResourceLoader.exists(fill_path):
		bar.texture_progress = load(fill_path) as Texture2D
	bar.min_value = 0.0
	bar.max_value = maxf(1.0, max_val)
	bar.value = clampf(cur_val, 0.0, bar.max_value)
	bar.custom_minimum_size = min_size
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar

static func create_mobile_theme() -> Theme:
	var theme := Theme.new()

	# 1. Global Bold Sans-Serif Game Typography + Crisp Dark Outlines & Shadows
	var game_font: Font = get_game_font()
	if game_font != null:
		theme.default_font = game_font
	theme.default_font_size = 15

	# 2. Premium Chamfered Dark Slate-Navy + 2px Gold StyleBoxFlat Foundation (>=12px padding)
	var flat_panel: StyleBoxFlat = create_flat_plate_stylebox(
		Color(0.071, 0.102, 0.169, 0.96), # #121A2B deep slate-navy
		PALETTE_GOLD_BORDER,              # #D9A84E burnished gold 2px border
		2,
		8,
		16.0,
		14.0,
		1                                 # 45-degree octagonal chamfered corners
	)
	theme.set_stylebox("panel", "PanelContainer", flat_panel)
	theme.set_stylebox("panel", "Panel", flat_panel)
	theme.set_stylebox("panel", "PopupPanel", flat_panel)
	theme.set_stylebox("panel", "PopupMenu", flat_panel)

	# 3. Default ProgressBar StyleBoxFlat + Texture bindings
	var pb_bg_flat: StyleBoxFlat = create_flat_plate_stylebox(
		Color("0B111E"), Color("475569"), 2, 5, 4.0, 2.0, 1
	)
	var pb_fill_flat: StyleBoxFlat = create_flat_plate_stylebox(
		Color("22C55E"), Color("86EFAC"), 1, 4, 2.0, 2.0, 1
	)
	pb_fill_flat.shadow_size = 0
	theme.set_stylebox("background", "ProgressBar", pb_bg_flat)
	theme.set_stylebox("fill", "ProgressBar", pb_fill_flat)
	if ResourceLoader.exists(UI_HP_BAR_BG_PATH) and ResourceLoader.exists(UI_HP_BAR_FILL_PATH):
		var pb_bg_tex: Texture2D = load(UI_HP_BAR_BG_PATH) as Texture2D
		var pb_fill_tex: Texture2D = load(UI_HP_BAR_FILL_PATH) as Texture2D
		if pb_bg_tex and pb_fill_tex:
			var pb_bg := StyleBoxTexture.new()
			pb_bg.texture = pb_bg_tex
			pb_bg.texture_margin_left = 8.0
			pb_bg.texture_margin_right = 8.0
			pb_bg.texture_margin_top = 6.0
			pb_bg.texture_margin_bottom = 6.0
			var pb_fill := StyleBoxTexture.new()
			pb_fill.texture = pb_fill_tex
			pb_fill.texture_margin_left = 8.0
			pb_fill.texture_margin_right = 8.0
			pb_fill.texture_margin_top = 6.0
			pb_fill.texture_margin_bottom = 6.0
			theme.set_stylebox("background", "ProgressBar", pb_bg)
			theme.set_stylebox("fill", "ProgressBar", pb_fill)

	# 4. Premium StyleBoxFlat System for Buttons, OptionButtons & Controls
	# Dark slate-navy backgrounds, crisp 2px burnished-gold / cyan borders, >=14px padding!
	var btn_normal: StyleBoxFlat = create_flat_plate_stylebox(
		PALETTE_SLATE_BG,     # #182235
		PALETTE_GOLD_BORDER,  # #D9A84E 2px gold border
		2,
		6,
		14.0,
		10.0,
		1
	)
	var btn_hover: StyleBoxFlat = create_flat_plate_stylebox(
		PALETTE_SLATE_HOVER,  # #23324D illuminated slate
		PALETTE_GOLD_BRIGHT,  # #FFE082 bright gold highlight
		2,
		6,
		14.0,
		10.0,
		1
	)
	var btn_pressed: StyleBoxFlat = create_flat_plate_stylebox(
		PALETTE_SLATE_PRESSED,# #101726 depressed slate
		PALETTE_CYAN_ACCENT,  # #38E8FF crisp cyan active rim
		2,
		6,
		14.0,
		11.0,
		1
	)
	btn_pressed.content_margin_bottom = 9.0
	var btn_focus: StyleBoxFlat = create_flat_plate_stylebox(
		PALETTE_SLATE_HOVER,
		PALETTE_CYAN_ACCENT,
		2,
		6,
		14.0,
		10.0,
		1
	)
	var btn_disabled: StyleBoxFlat = create_flat_plate_stylebox(
		Color(0.067, 0.094, 0.149, 0.82),
		Color("3B4963"),
		2,
		6,
		14.0,
		10.0,
		1
	)
	btn_disabled.shadow_size = 0

	for ctrl_type in ["Button", "OptionButton", "MenuButton"]:
		theme.set_stylebox("normal", ctrl_type, btn_normal)
		theme.set_stylebox("hover", ctrl_type, btn_hover)
		theme.set_stylebox("pressed", ctrl_type, btn_pressed)
		theme.set_stylebox("focus", ctrl_type, btn_focus)
		theme.set_stylebox("disabled", ctrl_type, btn_disabled)
		theme.set_color("font_color", ctrl_type, PALETTE_CREAM_TEXT)
		theme.set_color("font_hover_color", ctrl_type, Color.WHITE)
		theme.set_color("font_pressed_color", ctrl_type, PALETTE_GOLD_BRIGHT)
		theme.set_color("font_focus_color", ctrl_type, Color.WHITE)
		theme.set_color("font_disabled_color", ctrl_type, Color(0.56, 0.62, 0.72, 0.78))
		theme.set_color("font_outline_color", ctrl_type, Color(0.02, 0.04, 0.09, 0.94))
		theme.set_constant("outline_size", ctrl_type, 2)
		theme.set_constant("h_separation", ctrl_type, 8)
		theme.set_font_size("font_size", ctrl_type, 15)

	# Illustrated plates are opt-in via style_themed_button(), keeping compact
	# shared controls on the predictable 2px StyleBoxFlat foundation.

	# 5. Labels & Header Typography (Bold, shadowed, outlined for mobile readability)
	theme.set_color("font_color", "Label", Color.WHITE)
	theme.set_color("font_outline_color", "Label", Color(0.02, 0.04, 0.09, 0.90))
	theme.set_constant("outline_size", "Label", 2)
	theme.set_color("font_shadow_color", "Label", Color(0.0, 0.0, 0.0, 0.75))
	theme.set_constant("shadow_offset_x", "Label", 1)
	theme.set_constant("shadow_offset_y", "Label", 2)
	theme.set_font_size("font_size", "Label", 15)

	for hdr_type in ["HeaderLarge", "HeaderMedium", "HeaderSmall"]:
		theme.set_type_variation(hdr_type, "Label")
		theme.set_color("font_color", hdr_type, PALETTE_GOLD_BRIGHT)
		theme.set_color("font_outline_color", hdr_type, Color(0.04, 0.03, 0.01, 0.96))
		theme.set_constant("outline_size", hdr_type, 4 if hdr_type == "HeaderLarge" else 3)
	theme.set_font_size("font_size", "HeaderLarge", 28)
	theme.set_font_size("font_size", "HeaderMedium", 21)
	theme.set_font_size("font_size", "HeaderSmall", 17)

	# 6. TabContainer & TabBar — Chamfered Burnished-Gold Selected Tab + Dark Slate Unselected
	# Replaces the old #3B82F6 programmer blue with the reference Empire Shop / Settings tabs!
	var tab_panel: StyleBoxFlat = create_flat_plate_stylebox(
		Color(0.075, 0.106, 0.176, 0.97),
		PALETTE_GOLD_BORDER,
		2,
		6,
		16.0,
		16.0,
		1
	)
	theme.set_stylebox("panel", "TabContainer", tab_panel)

	var tab_selected := StyleBoxFlat.new()
	tab_selected.bg_color = Color("C9922C")
	tab_selected.border_color = PALETTE_GOLD_BRIGHT
	tab_selected.border_width_top = 2
	tab_selected.border_width_left = 2
	tab_selected.border_width_right = 2
	tab_selected.border_width_bottom = 0
	tab_selected.corner_radius_top_left = 6
	tab_selected.corner_radius_top_right = 6
	tab_selected.corner_detail = 1
	tab_selected.content_margin_left = 16.0
	tab_selected.content_margin_right = 16.0
	tab_selected.content_margin_top = 9.0
	tab_selected.content_margin_bottom = 9.0

	var tab_unselected := StyleBoxFlat.new()
	tab_unselected.bg_color = PALETTE_SLATE_BG
	tab_unselected.border_color = Color("4A5B78")
	tab_unselected.border_width_top = 2
	tab_unselected.border_width_left = 2
	tab_unselected.border_width_right = 2
	tab_unselected.border_width_bottom = 0
	tab_unselected.corner_radius_top_left = 6
	tab_unselected.corner_radius_top_right = 6
	tab_unselected.corner_detail = 1
	tab_unselected.content_margin_left = 16.0
	tab_unselected.content_margin_right = 16.0
	tab_unselected.content_margin_top = 9.0
	tab_unselected.content_margin_bottom = 9.0

	var tab_hovered := tab_unselected.duplicate() as StyleBoxFlat
	tab_hovered.bg_color = PALETTE_SLATE_HOVER
	tab_hovered.border_color = PALETTE_GOLD_BORDER

	for ctrl_type in ["TabContainer", "TabBar"]:
		theme.set_stylebox("tab_selected", ctrl_type, tab_selected)
		theme.set_stylebox("tab_unselected", ctrl_type, tab_unselected)
		theme.set_stylebox("tab_hovered", ctrl_type, tab_hovered)
		theme.set_color("font_selected_color", ctrl_type, Color("FFFDF5"))
		theme.set_color("font_unselected_color", ctrl_type, Color("B8C7DE"))
		theme.set_color("font_hovered_color", ctrl_type, Color.WHITE)
		theme.set_color("font_outline_color", ctrl_type, Color(0.05, 0.04, 0.02, 0.92))
		theme.set_constant("outline_size", ctrl_type, 2)
		theme.set_font_size("font_size", ctrl_type, 15)

	# 7. Sliders & ScrollBars — Cyan energy fill + burnished gold grabbers
	var slider_rail := StyleBoxFlat.new()
	slider_rail.bg_color = Color("0B1220")
	slider_rail.border_color = Color("364663")
	slider_rail.set_border_width_all(1)
	slider_rail.set_corner_radius_all(4)
	slider_rail.content_margin_top = 5.0
	slider_rail.content_margin_bottom = 5.0

	var slider_fill := StyleBoxFlat.new()
	slider_fill.bg_color = Color("26D4EC")
	slider_fill.border_color = Color("99F6FF")
	slider_fill.set_border_width_all(1)
	slider_fill.set_corner_radius_all(4)
	slider_fill.content_margin_top = 5.0
	slider_fill.content_margin_bottom = 5.0

	theme.set_stylebox("slider", "HSlider", slider_rail)
	theme.set_stylebox("grabber_area", "HSlider", slider_fill)
	theme.set_stylebox("grabber_area_highlight", "HSlider", slider_fill)

	var scroll_bg := StyleBoxFlat.new()
	scroll_bg.bg_color = Color(0.05, 0.08, 0.14, 0.78)
	scroll_bg.set_corner_radius_all(4)
	scroll_bg.content_margin_left = 4.0
	scroll_bg.content_margin_right = 4.0
	scroll_bg.content_margin_top = 4.0
	scroll_bg.content_margin_bottom = 4.0

	var scroll_grab := StyleBoxFlat.new()
	scroll_grab.bg_color = PALETTE_GOLD_BORDER
	scroll_grab.set_corner_radius_all(4)
	var scroll_grab_hl := scroll_grab.duplicate() as StyleBoxFlat
	scroll_grab_hl.bg_color = PALETTE_GOLD_BRIGHT
	for sb_type in ["VScrollBar", "HScrollBar"]:
		theme.set_stylebox("scroll", sb_type, scroll_bg)
		theme.set_stylebox("grabber", sb_type, scroll_grab)
		theme.set_stylebox("grabber_highlight", sb_type, scroll_grab_hl)
		theme.set_stylebox("grabber_pressed", sb_type, scroll_grab_hl)

	# Text inputs, scroll surfaces and toggles share the same interaction palette.
	theme.set_stylebox("normal", "LineEdit", btn_normal)
	theme.set_stylebox("focus", "LineEdit", btn_focus)
	theme.set_stylebox("read_only", "LineEdit", btn_disabled)
	theme.set_color("font_color", "LineEdit", PALETTE_CREAM_TEXT)
	theme.set_color("caret_color", "LineEdit", PALETTE_CYAN_ACCENT)
	theme.set_color("selection_color", "LineEdit", Color("315E79"))
	theme.set_stylebox("panel", "ScrollContainer", create_flat_plate_stylebox(
		PALETTE_SLATE_DEEP, Color("364663"), 2, 6, 12, 12))
	for toggle_type in ["CheckBox", "CheckButton"]:
		theme.set_stylebox("normal", toggle_type, btn_normal)
		theme.set_stylebox("hover", toggle_type, btn_hover)
		theme.set_stylebox("pressed", toggle_type, btn_pressed)
		theme.set_stylebox("focus", toggle_type, btn_focus)
		theme.set_stylebox("disabled", toggle_type, btn_disabled)
		theme.set_color("font_color", toggle_type, PALETTE_CREAM_TEXT)
		theme.set_color("font_pressed_color", toggle_type, PALETTE_GOLD_BRIGHT)
		theme.set_color("font_disabled_color", toggle_type, PALETTE_MUTED_TEXT)
		theme.set_constant("h_separation", toggle_type, 12)

	return theme

# World-map HUD only. Shared theme helpers above are intentionally unchanged.
var _profile_panel: PanelContainer
var _resource_center: HBoxContainer
var _utility_row: HBoxContainer
var _hud_details: PanelContainer
var _mail_alert: PanelContainer
var _resource_pills: Array[PanelContainer] = []

func _make_pill(border_col: Color, font_col: Color) -> Array:
	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", create_flat_plate_stylebox(
		PALETTE_SLATE_DEEP, border_col, 2, 6, 12, 8))
	var lbl := Label.new()
	lbl.add_theme_color_override("font_color", font_col)
	lbl.add_theme_font_size_override("font_size", 13)
	badge.add_child(lbl)
	return [badge, lbl]

## Explicit margins keep container content clear of the 2px plate rims.
func _hud_margin(parent: Node, padding: int = 12) -> MarginContainer:
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, padding)
	parent.add_child(margin)
	return margin

func _hud_icon(path: String, extent: int = 32) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = load(path) as Texture2D
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(extent, extent)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon

func _hud_resource(title: String, icon_path: String, accent: Color) -> Array:
	var pill := PanelContainer.new()
	pill.name = title + "Pill"
	pill.tooltip_text = title
	pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pill.add_theme_stylebox_override("panel", create_flat_plate_stylebox(
		PALETTE_SLATE_DEEP, accent, 2, 6, 0, 0))
	var margins: MarginContainer = _hud_margin(pill, 6)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	margins.add_child(row)
	row.add_child(_hud_icon(icon_path, 28))
	var value := Label.new()
	value.name = "Balance"
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	value.add_theme_font_size_override("font_size", 17)
	value.add_theme_color_override("font_color", accent.lightened(0.25))
	row.add_child(value)
	var plus := Button.new()
	plus.name = "AddCurrency"
	plus.text = "+"
	plus.custom_minimum_size = Vector2(44, 44)
	plus.add_theme_font_size_override("font_size", 22)
	style_small_chrome_button(plus)
	plus.tooltip_text = "Open shop — " + title
	plus.pressed.connect(_on_shop_pressed)
	row.add_child(plus)
	_resource_pills.append(pill)
	_resource_center.add_child(pill)
	return [pill, value, plus]

func _setup_unified_top_hud() -> void:
	# A transparent, non-blocking full-width anchor band, not one giant HBox.
	top_hud_bar = PanelContainer.new()
	top_hud_bar.name = "TopHUDBar"
	top_hud_bar.theme = ui_theme
	top_hud_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hud_bar.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_ensure_hud_root().add_child(top_hud_bar)
	var band := Control.new()
	band.name = "AnchorBand"
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hud_bar.add_child(band)

	_profile_panel = PanelContainer.new()
	_profile_panel.name = "ProfileBlock"
	_profile_panel.add_theme_stylebox_override("panel", create_flat_plate_stylebox(
		PALETTE_SLATE_BG, PALETTE_GOLD_BORDER, 2, 10, 0, 0))
	band.add_child(_profile_panel)
	var profile_row := HBoxContainer.new()
	profile_row.add_theme_constant_override("separation", 8)
	_hud_margin(_profile_panel, 8).add_child(profile_row)
	var avatar_column := VBoxContainer.new()
	avatar_column.name = "AvatarAndXP"
	avatar_column.add_theme_constant_override("separation", 1)
	profile_row.add_child(avatar_column)
	avatar_column.add_child(_hud_icon(UI_COMMANDER_MEDALLION_PATH, 40))
	var xp := ProgressBar.new()
	xp.name = "PlaceholderXP"
	xp.custom_minimum_size = Vector2(40, 6)
	xp.show_percentage = false
	xp.value = 50.0
	xp.tooltip_text = "XP: placeholder, not connected to progression"
	xp.add_theme_stylebox_override("background", create_flat_plate_stylebox(Color("211a19"), Color("100d0b"), 1, 2, 0, 0))
	xp.add_theme_stylebox_override("fill", create_flat_plate_stylebox(Color("f4bf3d"), Color("ad7620"), 1, 2, 0, 0))
	avatar_column.add_child(xp)
	var profile_text := VBoxContainer.new()
	profile_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	profile_text.alignment = BoxContainer.ALIGNMENT_CENTER
	profile_text.add_theme_constant_override("separation", 0)
	profile_row.add_child(profile_text)
	commander_label = Label.new()
	commander_label.text = "COMMANDER"
	commander_label.add_theme_font_size_override("font_size", 14)
	profile_text.add_child(commander_label)
	commander_level_label = Label.new()
	commander_level_label.add_theme_font_size_override("font_size", 11)
	commander_level_label.add_theme_color_override("font_color", PALETTE_GOLD_BRIGHT)
	profile_text.add_child(commander_level_label)
	var details_btn := Button.new()
	details_btn.text = "..."
	details_btn.tooltip_text = "Sanctuary status, faction, ranks, trophies and inventory"
	details_btn.custom_minimum_size = Vector2(44, 44)
	_tune_hud_button(details_btn, 10, 6)
	details_btn.pressed.connect(func(): _hud_details.visible = not _hud_details.visible)
	profile_row.add_child(details_btn)

	_resource_center = HBoxContainer.new()
	_resource_center.name = "ResourceCenter"
	_resource_center.alignment = BoxContainer.ALIGNMENT_CENTER
	_resource_center.add_theme_constant_override("separation", 10)
	band.add_child(_resource_center)
	var gold_pair: Array = _hud_resource("Gold", "res://Assets/UI/Currency/Gold_N_Coin.png", PALETTE_GOLD_BORDER)
	gold_pill = gold_pair[0]
	gold_label = gold_pair[1]
	var gems_pair: Array = _hud_resource("Gems", "res://Assets/UI/Icons/Icon_Gem_Purple.png", Color("C58AFF"))
	gems_label = gems_pair[1]

	_utility_row = HBoxContainer.new()
	_utility_row.name = "TopBarUtilities"
	_utility_row.alignment = BoxContainer.ALIGNMENT_END
	_utility_row.add_theme_constant_override("separation", 8)
	band.add_child(_utility_row)
	settings_gear_button = _hud_utility("SettingsGearButton", "SETTINGS",
		"res://Assets/UI/Icons/Icon_Settings_Gear.png", _on_settings_gear_pressed)
	var mail_btn: Button = _hud_utility("TopMailboxButton", "MAIL", "", _on_mailbox_pressed)
	mailbox_icon_rect = _hud_icon("res://Assets/UI/Icons/Icon_Mail_Envelope.png", 28)
	mailbox_icon_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mailbox_icon_rect.offset_left = 8
	mailbox_icon_rect.offset_right = -8
	mailbox_icon_rect.offset_top = 8
	mailbox_icon_rect.offset_bottom = -8
	mailbox_icon_rect.custom_minimum_size = Vector2.ZERO
	mail_btn.add_child(mailbox_icon_rect)
	_mail_alert = PanelContainer.new()
	_mail_alert.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mail_alert.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_mail_alert.offset_left = -14
	_mail_alert.offset_right = 4
	_mail_alert.offset_top = -4
	_mail_alert.offset_bottom = 14
	_mail_alert.add_theme_stylebox_override("panel", create_flat_plate_stylebox(
		Color("B42332"), PALETTE_GOLD_BRIGHT, 1, 8, 2, 0))
	var alert_label := Label.new()
	alert_label.text = "!"
	alert_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	alert_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	alert_label.add_theme_font_size_override("font_size", 12)
	_mail_alert.add_child(alert_label)
	mail_btn.add_child(_mail_alert)
	_hud_utility("TopQuestsButton", "QUESTS", "res://Assets/UI/Icons/Icon_Credits_Scroll.png", _on_left_quests_pressed)
	_setup_hud_details()

func _hud_utility(node_name: String, caption: String, icon_path: String, action: Callable) -> Button:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	_utility_row.add_child(column)
	var button := Button.new()
	button.name = node_name
	button.custom_minimum_size = Vector2(44, 44)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.tooltip_text = caption.capitalize()
	style_square_icon_button(button, icon_path)
	button.add_theme_constant_override("icon_max_width", 28)
	button.pressed.connect(action)
	column.add_child(button)
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 9)
	column.add_child(label)
	return button

## Secondary controls stay reachable without crowding the primary resource scan.
func _setup_hud_details() -> void:
	_hud_details = PanelContainer.new()
	_hud_details.name = "SanctuaryDetails"
	_hud_details.theme = ui_theme
	_hud_details.visible = false
	_ensure_hud_root().add_child(_hud_details)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_hud_details.add_child(scroll)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)
	_hud_details.z_index = 5
	for kind in ["clock", "builders", "style", "league"]:
		var pair: Array = _make_pill(PALETTE_GOLD_BORDER, PALETTE_CREAM_TEXT)
		column.add_child(pair[0])
		match kind:
			"clock":
				day_clock_pill = pair[0]
				day_clock_label = pair[1]
			"builders": builders_label = pair[1]
			"style": style_label = pair[1]
			"league": league_label = pair[1]
	faction_button = Button.new()
	faction_button.custom_minimum_size.y = 44
	faction_button.pressed.connect(func(): GameManager.cycle_selected_faction())
	column.add_child(faction_button)
	for entry in [["RANKS", _on_leaderboard_pressed], ["TROPHIES", _on_achievements_pressed],
		["INVENTORY", _on_inventory_nav_pressed], ["CLOSE", func(): _hud_details.hide()]]:
		var button := Button.new()
		button.text = entry[0]
		button.custom_minimum_size.y = 44
		var action: Callable = entry[1]
		button.pressed.connect(func():
			_hud_details.hide()
			action.call()
		)
		column.add_child(button)

## Left-edge vertical action stack (BUILD / SHIELD / QUESTS), hovering over the map
## just below the top bar. BUILD opens the build shop; SHIELD recentres on the
## sanctuary; QUESTS highlights the visible quest tracker.
var _left_action_stack: VBoxContainer

func _setup_left_action_stack() -> void:
	_left_action_stack = VBoxContainer.new()
	_left_action_stack.name = "LeftActionStack"
	_left_action_stack.theme = ui_theme
	_left_action_stack.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_left_action_stack.offset_left = 12.0
	_left_action_stack.offset_top = 74.0
	_left_action_stack.offset_right = 168.0
	# Height is derived from the children (3 x 52 + 2 x 8 gap); a fixed bottom
	# would leave dead space the container cannot use.
	_left_action_stack.offset_bottom = 74.0 + 3.0 * 52.0 + 2.0 * 8.0
	_left_action_stack.add_theme_constant_override("separation", 20)
	_ensure_hud_root().add_child(_left_action_stack)

	_left_action_stack.add_child(_make_side_action("BUILD", PALETTE_GOLD_BORDER, _on_shop_pressed))
	_left_action_stack.add_child(_make_side_action("SHIELD", PALETTE_GOLD_BORDER, _on_base_tab_pressed))
	_left_action_stack.add_child(_make_side_action("QUESTS", PALETTE_GOLD_BORDER, _on_left_quests_pressed))


func _update_build_pulse() -> void:
	if not is_instance_valid(_left_action_stack):
		return
	var button: Button = _left_action_stack.get_node_or_null("SideActionBuild") as Button
	if button == null:
		return
	if GameManager.has_placed_town_hall():
		if _build_pulse and _build_pulse.is_valid():
			_build_pulse.kill()
		button.modulate = Color.WHITE
	elif not _build_pulse or not _build_pulse.is_valid():
		_build_pulse = create_tween().set_loops()
		_build_pulse.tween_property(button, "modulate", Color(1.18, 1.12, 0.85, 1.0), 1.0)
		_build_pulse.tween_property(button, "modulate", Color.WHITE, 1.0)

## Large label plate used by the left action stack.
func _make_side_action(label_text: String, accent: Color, action: Callable) -> Button:
	var btn := Button.new()
	btn.name = "SideAction" + label_text.capitalize()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(156, 52)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	style_themed_button(btn)
	var icons: Dictionary = {
		"BUILD": "Icon_Build_Hammer", "SHIELD": "Icon_Shield_Gold", "QUESTS": "Icon_Credits_Scroll"
	}
	style_button_icon(btn, "res://Assets/UI/Icons/%s.png" % icons[label_text])
	btn.add_theme_constant_override("icon_max_width", 30)
	btn.add_theme_constant_override("h_separation", 8)
	btn.add_theme_color_override("font_color", accent.lightened(0.4))
	btn.tooltip_text = "Open build shop" if label_text == "BUILD" else "Show current quest"
	if label_text == "SHIELD":
		btn.tooltip_text = "Recenter sanctuary — timed shields are not available in this build"
	btn.pressed.connect(action)
	return btn

## Bring the quest tracker to the player's attention (it lives top-right).
func _on_left_quests_pressed() -> void:
	if quest_card == null or not is_instance_valid(quest_card):
		return
	quest_card.pivot_offset = quest_card.size * 0.5
	var tw: Tween = create_tween()
	tw.tween_property(quest_card, "modulate", Color(1.6, 1.45, 1.0, 1.0), 0.12)
	tw.tween_property(quest_card, "modulate", Color.WHITE, 0.30)

func _setup_quest_tracker_hud() -> void:
	quest_card = PanelContainer.new()
	quest_card.name = "QuestCard"
	quest_card.theme = ui_theme
	quest_card.clip_contents = true
	# Native anchor: pinned to the top-right corner, sized by offsets.
	quest_card.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	quest_card.offset_left = -337.0
	quest_card.offset_right = -12.0
	quest_card.offset_top = 64.0
	quest_card.offset_bottom = 138.0

	quest_card.add_theme_stylebox_override("panel", create_flat_plate_stylebox(
		PALETTE_SLATE_DEEP, PALETTE_GOLD_BORDER, 2, 8, 14, 12))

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
	quest_progress_label.max_lines_visible = 3
	quest_progress_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	quest_progress_label.add_theme_font_size_override("font_size", 12)
	vbox.add_child(quest_progress_label)

	_ensure_hud_root().add_child(quest_card)

# --- WORLD MAP DESTINATIONS: BASE / ROSTER / ARENA / SHOP ---

func _setup_world_bottom_nav() -> void:
	var legacy_hbox: HBoxContainer = get_node_or_null("HBoxContainer") as HBoxContainer
	if legacy_hbox:
		legacy_hbox.hide()
	bottom_nav_panel = PanelContainer.new()
	bottom_nav_panel.name = "CornerNavigation"
	bottom_nav_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_nav_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_ensure_hud_root().add_child(bottom_nav_panel)
	var layer := Control.new()
	layer.name = "CornerLayer"
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_nav_panel.add_child(layer)
	_corner_menu_button = _make_corner_button("Menu", "res://Assets/UI/Navigation/Menu.svg", func(): _corner_menu_panel.visible = not _corner_menu_panel.visible)
	_corner_shop_button = _make_corner_button("Shop", "res://Assets/UI/Navigation/Cart.svg", _on_shop_pressed)
	_corner_arena_button = _make_corner_button("Arena", "res://Assets/UI/Icons/Icon_Arena_Swords.png", _on_attack_menu_pressed)
	layer.add_child(_corner_menu_button)
	layer.add_child(_corner_shop_button)
	layer.add_child(_corner_arena_button)
	_corner_menu_panel = PanelContainer.new()
	_corner_menu_panel.name = "CornerMenu"
	_corner_menu_panel.theme = ui_theme
	_corner_menu_panel.visible = false
	_corner_menu_panel.add_theme_stylebox_override("panel", create_panel_stylebox(12.0, 10.0))
	layer.add_child(_corner_menu_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	_corner_menu_panel.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 5)
	scroll.add_child(list)
	var entries: Array = [
		["ROSTER", "res://Assets/UI/Icons/Icon_Roster_Helmet.png", _on_roster_pressed],
		["BASE", "res://Assets/UI/Navigation/Base.svg", _on_base_tab_pressed],
		["INVENTORY", "res://Assets/UI/Navigation/Inventory.svg", _on_inventory_nav_pressed],
		["ARMORY · COMING SOON", "res://Assets/UI/Navigation/Armory.svg", Callable()],
		["ACHIEVEMENTS", "res://Assets/UI/Icons/Icon_Shield_Gold.png", _on_achievements_pressed],
		["RANKS", "res://Assets/UI/Icons/Icon_Campaign_Flag.png", _on_leaderboard_pressed],
		["MAIL", "res://Assets/UI/Icons/Icon_Mail_Envelope.png", _on_mailbox_pressed],
		["SETTINGS", "res://Assets/UI/Icons/Icon_Settings_Gear.png", _on_settings_gear_pressed],
		["CLAN · COMING SOON", "res://Assets/UI/Icons/Icon_Shield_Gold.png", Callable()],
	]
	for entry in entries:
		var action: Callable = entry[2]
		var item := Button.new()
		item.text = entry[0]
		item.custom_minimum_size.y = 48
		item.alignment = HORIZONTAL_ALIGNMENT_LEFT
		item.clip_text = true
		item.disabled = not action.is_valid()
		style_button_icon(item, entry[1])
		item.add_theme_constant_override("icon_max_width", 28)
		item.add_theme_constant_override("h_separation", 12)
		item.pressed.connect(func():
			_corner_menu_panel.hide()
			if action.is_valid():
				action.call()
		)
		list.add_child(item)

func _make_corner_button(label: String, icon_path: String, action: Callable) -> Button:
	var button := Button.new()
	button.tooltip_text = label
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.expand_icon = true
	button.icon = load(icon_path) as Texture2D
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("253a4b") if state in ["hover", "focus"] else Color("101c2c")
		box.border_color = Color("ffe3a0") if state == "hover" else Color("bc8b46")
		box.set_border_width_all(3)
		box.set_corner_radius_all(100)
		box.content_margin_left = 15
		box.content_margin_right = 15
		box.content_margin_top = 15
		box.content_margin_bottom = 15
		button.add_theme_stylebox_override(state, box)
	button.pressed.connect(action)
	return button


func _setup_placement_cancel() -> void:
	_placement_cancel_button = Button.new()
	_placement_cancel_button.name = "CancelBuildingPlacement"
	_placement_cancel_button.text = "CANCEL PLACEMENT"
	_placement_cancel_button.tooltip_text = "Cancel without purchasing"
	_placement_cancel_button.visible = false
	_placement_cancel_button.custom_minimum_size = Vector2(0, 44)
	style_themed_button(_placement_cancel_button)
	_ensure_hud_root().add_child(_placement_cancel_button)
	_placement_spacing_label = Label.new()
	_placement_spacing_label.name = "BuildingSpacingHint"
	_placement_spacing_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_placement_spacing_label.add_theme_font_size_override("font_size", 14)
	_placement_spacing_label.add_theme_color_override("font_color", Color("f5d78c"))
	_placement_spacing_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	_placement_spacing_label.add_theme_constant_override("shadow_offset_x", 1)
	_placement_spacing_label.add_theme_constant_override("shadow_offset_y", 2)
	_placement_spacing_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_placement_spacing_label.visible = false
	_ensure_hud_root().add_child(_placement_spacing_label)
	_placement_cancel_button.pressed.connect(func() -> void:
		var map: Node = get_parent()
		var manager: Node = map.get_node_or_null("BuildingManager") if map else null
		if manager and manager.has_method("cancel_placement"):
			manager.call("cancel_placement")
	)

func set_build_placement_active(active: bool) -> void:
	if is_instance_valid(_placement_cancel_button):
		_placement_cancel_button.visible = active
	if is_instance_valid(_placement_spacing_label):
		_placement_spacing_label.visible = active

func set_build_placement_spacing(valid: bool, crowded: bool) -> void:
	if not is_instance_valid(_placement_spacing_label):
		return
	_placement_spacing_label.text = "Cannot place here" if not valid else ("Close to another building · leave space for paths" if crowded else "Good spacing · leave room for upgrades")
	_placement_spacing_label.add_theme_color_override("font_color", Color("ff8880") if not valid else (Color("ffd47a") if crowded else Color("aaf5c0")))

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
	_ensure_hud_root().add_child(toast_panel)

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
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	toast_panel.modulate.a = 0.0
	_toast_tween = create_tween()
	_toast_tween.tween_property(toast_panel, "modulate:a", 1.0, 0.20)
	_toast_tween.tween_interval(2.0)
	_toast_tween.tween_property(toast_panel, "modulate:a", 0.0, 0.22)
	_toast_tween.tween_callback(func():
		if is_instance_valid(toast_panel):
			toast_panel.visible = false
	)

# --- UI SIGNAL HANDLERS ---

func _hud_amount(amount: int) -> String:
	# Show the exact amount; tooltip retains the full value at compact sizes.
	return str(amount)

func _refresh_gold_pill() -> void:
	if gold_label:
		gold_label.text = _hud_amount(GameManager.current_gold)
		gold_pill.tooltip_text = "Gold: %d / %d capacity" % [GameManager.current_gold, GameManager.max_gold_capacity]

func _on_gems_changed(new_gems: int) -> void:
	if gems_label:
		gems_label.text = _hud_amount(new_gems)
		gems_label.tooltip_text = "Gems: %d" % new_gems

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
		quest_title_label.text = "QUEST #%d  •  +%dG / %d Gems" % [GameManager._quest_index + 1, reward, gems]
		quest_progress_label.text = "%s  [%d / %d]" % [
			str(quest.get("desc", "Complete Objective")),
			int(quest.get("progress", 0)),
			int(quest.get("target", 1))
		]

	quest_card.tooltip_text = quest_title_label.text + "\n" + quest_progress_label.text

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
	if is_instance_valid(_hud_details):
		_hud_details.hide()
	if not ResourceLoader.exists(SETTINGS_SCENE_PATH):
		return
	var scene: PackedScene = load(SETTINGS_SCENE_PATH) as PackedScene
	if scene:
		add_child(scene.instantiate())

## Public entry points for callers that are not the HUD's own buttons (the main
## menu hands these over when it routes into the hub with a panel pre-selected).
func open_shop_panel() -> void:
	_on_shop_pressed()

func open_roster_panel() -> void:
	_on_roster_pressed()

func _on_shop_pressed() -> void:
	if is_instance_valid(_corner_menu_panel):
		_corner_menu_panel.hide()
	if is_instance_valid(_hud_details):
		_hud_details.hide()
	var shop_ui: Node = get_parent().get_node_or_null("ShopUI")
	if shop_ui and shop_ui.has_method("open_shop"):
		shop_ui.open_shop()

func _on_roster_pressed() -> void:
	if is_instance_valid(_hud_details):
		_hud_details.hide()
	var r_ui: Node = get_parent().get_node_or_null("RosterUI")
	if r_ui and r_ui.has_method("open_roster"):
		r_ui.open_roster()

func _on_achievements_pressed() -> void:
	var a_ui: Node = get_parent().get_node_or_null("AchievementsUI")
	if a_ui and a_ui.has_method("open_panel"):
		a_ui.open_panel()

func _on_base_tab_pressed() -> void:
	if is_instance_valid(_hud_details):
		_hud_details.hide()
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
	if attack_menu_popup:
		attack_menu_popup.visible = false
	_exit_pvp_scouting()
	var main_node: Node = get_node_or_null("/root/Main")
	if main_node and main_node.has_method("go_to_combat"):
		main_node.go_to_combat()

func _on_arena_i_pressed() -> void:
	if attack_menu_popup:
		attack_menu_popup.hide()
	_exit_pvp_scouting()
	var main_node: Node = get_node_or_null("/root/Main")
	if main_node and main_node.has_method("go_to_arena_i"):
		main_node.call("go_to_arena_i")

# --- TASK 4: FACTION SELECTOR HUD HANDLER ---
func _on_faction_changed(new_faction: String) -> void:
	if faction_button:
		faction_button.text = "Faction: %s" % new_faction
		faction_button.modulate = GameManager.get_faction_color(new_faction)

# --- TASK 12: DYNAMIC BOUNCING TUTORIAL ARROW ---
func _setup_tutorial_arrow() -> void:
	tutorial_arrow_rect = TextureRect.new()
	tutorial_arrow_rect.name = "TutorialArrow"
	tutorial_arrow_rect.custom_minimum_size = Vector2(68, 92)
	tutorial_arrow_rect.size = Vector2(68, 92)
	tutorial_arrow_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tutorial_arrow_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tutorial_arrow_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _black_key_mat:
		tutorial_arrow_rect.material = _black_key_mat
	if ResourceLoader.exists(TUTORIAL_ARROW_PATH):
		tutorial_arrow_rect.texture = load(TUTORIAL_ARROW_PATH) as Texture2D
	tutorial_arrow_rect.visible = false
	_ensure_hud_root().add_child(tutorial_arrow_rect)

	tutorial_hint_label = Label.new()
	tutorial_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tutorial_hint_label.add_theme_font_size_override("font_size", 13)
	tutorial_hint_label.add_theme_color_override("font_color", Color("ffd86b"))
	tutorial_hint_label.position = Vector2(-65, -24)
	tutorial_hint_label.custom_minimum_size = Vector2(198, 22)
	tutorial_arrow_rect.add_child(tutorial_hint_label)

func _refresh_tutorial_arrow_state() -> void:
	if not tutorial_arrow_rect:
		return
	var th_count: int = GameManager.get_building_count_by_type("TownHall")
	var gm_count: int = GameManager.get_building_count_by_type("GoldMine")
	if th_count == 0:
		tutorial_arrow_rect.visible = true
		tutorial_arrow_rect.set_meta("target_mode", "grid")
		if tutorial_hint_label:
			tutorial_hint_label.text = "Place a Town Hall on the Grid!"
	elif gm_count == 0:
		tutorial_arrow_rect.visible = true
		tutorial_arrow_rect.set_meta("target_mode", "shop")
		if tutorial_hint_label:
			tutorial_hint_label.text = "Build a Gold Mine in Shop!"
	else:
		tutorial_arrow_rect.visible = false

func _animate_tutorial_arrow(delta: float) -> void:
	if not tutorial_arrow_rect or not tutorial_arrow_rect.visible:
		return
	_tutorial_bob_time += delta * 5.2
	var bob_y: float = sin(_tutorial_bob_time) * 10.0
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	if vp_size.x <= 0.0:
		vp_size = Vector2(1152.0, 648.0)

	var mode: String = str(tutorial_arrow_rect.get_meta("target_mode", "shop"))
	if mode == "grid":
		# 0 Town Halls -> Point straight to the center buildable grid!
		tutorial_arrow_rect.position = Vector2(vp_size.x * 0.5 - 34.0, vp_size.y * 0.42 - 92.0 + bob_y)
	else:
		# 0 Gold Mines -> Point directly at the Shop button!
		var shop_btn: Button = _corner_shop_button
		if shop_btn:
			var r: Rect2 = shop_btn.get_global_rect()
			tutorial_arrow_rect.position = Vector2(r.position.x + r.size.x * 0.5 - 34.0, r.position.y - 96.0 + bob_y)
		else:
			tutorial_arrow_rect.position = Vector2(220.0, vp_size.y - 175.0 + bob_y)

# --- TASK 15: NOTIFICATION MAILBOX & REWARDS POPUP ---
func _setup_mailbox_popup() -> void:
	mailbox_popup = PanelContainer.new()
	mailbox_popup.name = "MailboxPopup"
	mailbox_popup.theme = fantasy_theme if fantasy_theme else ui_theme
	mailbox_popup.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	mailbox_popup.offset_left = -280.0
	mailbox_popup.offset_right = 280.0
	mailbox_popup.offset_top = -180.0
	mailbox_popup.offset_bottom = 180.0
	mailbox_popup.mouse_filter = Control.MOUSE_FILTER_STOP
	mailbox_popup.visible = false
	_ensure_hud_root().add_child(mailbox_popup)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	mailbox_popup.add_child(vb)

	var hdr := Label.new()
	hdr.text = "📬 SANCTUARY MAILBOX & REWARDS"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 20)
	hdr.add_theme_color_override("font_color", Color("ffd86b"))
	vb.add_child(hdr)

	mailbox_list_vbox = VBoxContainer.new()
	mailbox_list_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mailbox_list_vbox.add_theme_constant_override("separation", 6)
	vb.add_child(mailbox_list_vbox)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	vb.add_child(btn_row)

	var claim_btn := Button.new()
	claim_btn.text = "Claim All Mail Rewards"
	claim_btn.custom_minimum_size = Vector2(200, 44)
	claim_btn.pressed.connect(func():
		var res: Dictionary = GameManager.claim_all_mailbox_rewards()
		if int(res.get("claimed_count", 0)) > 0:
			_show_toast("Claimed +%d Gold & +%d Gems from Mail!" % [int(res.get("gold", 0)), int(res.get("gems", 0))], Color("6bff95"))
		_rebuild_mailbox_list()
		_refresh_mailbox_badge()
	)
	btn_row.add_child(claim_btn)

	var close_btn := Button.new()
	style_close_button(close_btn, Vector2(128, 44), "Close")
	close_btn.pressed.connect(func(): mailbox_popup.visible = false)
	btn_row.add_child(close_btn)

func _refresh_mailbox_badge() -> void:
	if is_instance_valid(_mail_alert):
		_mail_alert.visible = GameManager.has_unclaimed_mail_or_rewards()

func _on_mailbox_pressed() -> void:
	if is_instance_valid(_hud_details):
		_hud_details.hide()
	if not mailbox_popup:
		return
	_rebuild_mailbox_list()
	mailbox_popup.visible = not mailbox_popup.visible

func _rebuild_mailbox_list() -> void:
	if not mailbox_list_vbox:
		return
	for child in mailbox_list_vbox.get_children():
		child.queue_free()

	for msg in GameManager.mailbox_messages:
		var lbl := Label.new()
		var claimed: bool = bool(msg.get("claimed", false))
		var status_tag: String = "[CLAIMED]" if claimed else "[NEW: +%dG +%d💎]" % [int(msg.get("gold", 0)), int(msg.get("gems", 0))]
		lbl.text = "%s %s — %s" % [status_tag, str(msg.get("title", "Mail")), str(msg.get("body", ""))]
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", Color("8d9cb5") if claimed else Color("fff4c4"))
		mailbox_list_vbox.add_child(lbl)

# --- TASK 14, 16, 17: LEADERBOARD, INVENTORY & SIMULATED PVP BASE SCOUTING ---
func _on_leaderboard_pressed() -> void:
	var lb: LeaderboardUI = get_parent().get_node_or_null("LeaderboardUI") as LeaderboardUI
	if lb:
		lb.show_leaderboard()

func _on_inventory_nav_pressed() -> void:
	open_inventory()

func open_inventory(category: String = "ALL", larva_machine: Node = null) -> void:
	var existing: Node = get_node_or_null("BreedDnaInventory")
	if existing:
		return
	var panel := Control.new()
	panel.name = "BreedDnaInventory"
	panel.set_script(load("res://Scripts/UI/InventoryScreen.gd"))
	panel.set("initial_category", category)
	panel.set("target_larva_machine", larva_machine)
	add_child(panel)

func _setup_attack_and_pvp_ui() -> void:
	attack_menu_popup = PanelContainer.new()
	attack_menu_popup.name = "AttackModeModal"
	attack_menu_popup.theme = ui_theme
	attack_menu_popup.mouse_filter = Control.MOUSE_FILTER_STOP
	attack_menu_popup.visible = false
	attack_menu_popup.z_index = 40
	attack_menu_popup.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_ensure_hud_root().add_child(attack_menu_popup)
	attack_menu_popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var stage := Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_STOP
	attack_menu_popup.add_child(stage)
	var background := TextureRect.new()
	background.texture = load("res://Assets/UI/BattleMode_Backdrop_Source.png") as Texture2D
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.02, 0.04, 0.55)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_battle_ambient_fx = load("res://Scripts/UI/CampaignArenaFX.gd").new()
	_battle_ambient_fx.set("effect", 0)
	_battle_ambient_fx.set("intensity", 0.65)
	stage.add_child(_battle_ambient_fx)
	_battle_ambient_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margins := MarginContainer.new()
	margins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margins.add_theme_constant_override(side, 20)
	stage.add_child(margins)
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	margins.add_child(content)
	var header := HBoxContainer.new()
	content.add_child(header)
	var title := Label.new()
	title.text = "CHOOSE YOUR BATTLE"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color("ffe3a0"))
	header.add_child(title)
	var close := Button.new()
	style_close_button(close, Vector2(46, 46), "×")
	close.pressed.connect(_close_battle_menu)
	header.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(scroll)
	var cards := HBoxContainer.new()
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards.add_theme_constant_override("separation", 16)
	scroll.add_child(cards)
	var arena_card := _make_battle_card("ARENA", "Campaign encounters or classic mutant battles.", "ARENA I CAMPAIGN", false, _on_arena_i_pressed, "CLASSIC ARENA", _on_fight_pressed)
	var raid_card := _make_battle_card("BASE RAID", "Attack and defend rival bases.", "COMING SOON", true, Callable())
	cards.add_child(arena_card)
	cards.add_child(raid_card)
	_fire_transition = load("res://Scripts/UI/BattleFireTransition.gd").new()
	_fire_transition.name = "FireTransition"
	_fire_transition.visible = false
	_fire_transition.z_index = 100
	_ensure_hud_root().add_child(_fire_transition)
	_fire_transition.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fire_transition.mouse_filter = Control.MOUSE_FILTER_STOP
	SettingsManager.changed.connect(_on_battle_fx_settings_changed)

	# Scout Base Banner UI (Task 17)
	pvp_scout_banner = PanelContainer.new()
	pvp_scout_banner.name = "ScoutBaseUI"
	pvp_scout_banner.theme = fantasy_theme if fantasy_theme else ui_theme
	pvp_scout_banner.anchor_left = 0.5
	pvp_scout_banner.anchor_right = 0.5
	pvp_scout_banner.anchor_top = 0.0
	pvp_scout_banner.anchor_bottom = 0.0
	pvp_scout_banner.offset_left = -310.0
	pvp_scout_banner.offset_right = 310.0
	pvp_scout_banner.offset_top = 96.0
	pvp_scout_banner.offset_bottom = 202.0
	pvp_scout_banner.visible = false
	_ensure_hud_root().add_child(pvp_scout_banner)

	var svb := VBoxContainer.new()
	svb.alignment = BoxContainer.ALIGNMENT_CENTER
	svb.add_theme_constant_override("separation", 8)
	pvp_scout_banner.add_child(svb)

	pvp_scout_label = Label.new()
	pvp_scout_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pvp_scout_label.add_theme_font_size_override("font_size", 16)
	pvp_scout_label.add_theme_color_override("font_color", Color("ff9e9e"))
	svb.add_child(pvp_scout_label)

	var shb := HBoxContainer.new()
	shb.alignment = BoxContainer.ALIGNMENT_CENTER
	shb.add_theme_constant_override("separation", 12)
	svb.add_child(shb)

	var raid_btn := Button.new()
	raid_btn.text = "⚔ Attack Base!"
	raid_btn.custom_minimum_size = Vector2(165, 42)
	raid_btn.pressed.connect(_on_fight_pressed)
	shb.add_child(raid_btn)

	var next_btn := Button.new()
	next_btn.text = "🔍 Next Target (25G)"
	next_btn.custom_minimum_size = Vector2(180, 42)
	next_btn.pressed.connect(func():
		if GameManager.spend_gold(25):
			_start_simulated_pvp_scout()
	)
	shb.add_child(next_btn)

	var home_btn := Button.new()
	home_btn.text = "🏠 Return Home"
	home_btn.custom_minimum_size = Vector2(155, 42)
	home_btn.pressed.connect(_exit_pvp_scouting)
	shb.add_child(home_btn)

func _make_battle_card(title_text: String, description: String, action_text: String, locked: bool, action: Callable, second_text: String = "", second_action: Callable = Callable()) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.custom_minimum_size = Vector2(250, 185)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.045, 0.055, 0.085, 0.92)
	box.border_color = Color("6f6c70") if locked else Color("d8a452")
	box.set_border_width_all(2)
	box.set_corner_radius_all(12)
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.content_margin_top = 16
	box.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", box)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)
	var title := Label.new()
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("9b9b9b") if locked else Color("ffe1a0"))
	col.add_child(title)
	var emblem := TextureRect.new()
	emblem.texture = load("res://Assets/UI/Navigation/Base.svg" if locked else "res://Assets/UI/Icons/Icon_Arena_Swords.png") as Texture2D
	emblem.custom_minimum_size = Vector2(42, 42)
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.modulate = Color(0.55, 0.55, 0.55, 0.85) if locked else Color.WHITE
	col.add_child(emblem)
	var body := Label.new()
	body.text = description
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(body)
	var button := Button.new()
	button.text = action_text
	button.custom_minimum_size.y = 48
	button.disabled = locked
	if action.is_valid():
		button.pressed.connect(action)
	col.add_child(button)
	if second_action.is_valid():
		var second := Button.new()
		second.text = second_text
		second.custom_minimum_size.y = 48
		second.pressed.connect(second_action)
		col.add_child(second)
	return panel

func _on_battle_fx_settings_changed() -> void:
	if is_instance_valid(_battle_ambient_fx):
		_battle_ambient_fx.visible = SettingsManager.menu_fx
	# If effects are disabled while opening, complete immediately rather than
	# leaving the curtain or its input blocker active.
	if _battle_transition_active and not SettingsManager.menu_fx:
		if _battle_transition_tween and _battle_transition_tween.is_valid():
			_battle_transition_tween.kill()
		_battle_transition_active = false
		if is_instance_valid(_fire_transition):
			_fire_transition.hide()
		if is_instance_valid(attack_menu_popup):
			attack_menu_popup.show()

func _close_battle_menu() -> void:
	if _battle_transition_tween and _battle_transition_tween.is_valid():
		_battle_transition_tween.kill()
	_battle_transition_active = false
	if is_instance_valid(_fire_transition):
		_fire_transition.hide()
	if is_instance_valid(attack_menu_popup):
		attack_menu_popup.hide()

func _on_attack_menu_pressed() -> void:
	if _battle_transition_active or not is_instance_valid(attack_menu_popup):
		return
	if attack_menu_popup.visible:
		_close_battle_menu()
		return
	if is_instance_valid(_hud_details):
		_hud_details.hide()
	if is_instance_valid(_corner_menu_panel):
		_corner_menu_panel.hide()
	_battle_ambient_fx.visible = SettingsManager.menu_fx
	if not SettingsManager.menu_fx:
		attack_menu_popup.show()
		return
	_battle_transition_active = true
	_fire_transition.set("progress", 0.0)
	var viewport_rect := get_viewport().get_visible_rect()
	if is_instance_valid(_corner_arena_button) and viewport_rect.size.x > 0.0 and viewport_rect.size.y > 0.0:
		var button_center := _corner_arena_button.get_global_rect().get_center() - viewport_rect.position
		_fire_transition.call("set_origin_uv", button_center / viewport_rect.size)
	_fire_transition.show()
	_battle_transition_tween = create_tween()
	_battle_transition_tween.tween_property(_fire_transition, "progress", 0.5, 0.48).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_battle_transition_tween.tween_callback(func(): attack_menu_popup.show())
	_battle_transition_tween.tween_property(_fire_transition, "progress", 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_battle_transition_tween.tween_callback(func():
		_fire_transition.hide()
		_battle_transition_active = false
	)

func _start_simulated_pvp_scout() -> void:
	if attack_menu_popup:
		attack_menu_popup.visible = false

	var wmap: WorldMap = get_parent() as WorldMap
	if not wmap:
		return

	var rivals: Array[String] = ["DarkLord99", "PyroQueen", "AetherBlade_X", "TideBreaker07", "VoidEmperor"]
	_current_pvp_rival_name = rivals[randi() % rivals.size()]

	var pool_scenes: Array[String] = ["TownHall", "GoldMine", "DefenseTower", "MilitaryBarracks", "LavaDragonLair", "Aviary"]
	var coords: Array[Vector2i] = [Vector2i(0, 0), Vector2i(-3, 2), Vector2i(3, -2), Vector2i(2, 3)]
	var count: int = randi_range(3, 4)
	var fake_buildings: Array[Dictionary] = []
	for i in range(count):
		var sc: String = "TownHall" if i == 0 else pool_scenes[1 + (randi() % (pool_scenes.size() - 1))]
		fake_buildings.append({
			"scene": sc,
			"cell": coords[i],
			"level": randi_range(1, 3)
		})

	wmap.enter_pvp_scout_mode(_current_pvp_rival_name, fake_buildings)
	if pvp_scout_label:
		pvp_scout_label.text = "🔍 SCOUT BASE: %s's Citadel  •  Loot Pool: %d Gold" % [_current_pvp_rival_name, randi_range(280, 650)]
	if pvp_scout_banner:
		pvp_scout_banner.visible = true

func _exit_pvp_scouting() -> void:
	if pvp_scout_banner:
		pvp_scout_banner.visible = false
	var wmap: WorldMap = get_parent() as WorldMap
	if wmap:
		wmap.exit_pvp_scout_mode(true)

# --- Responsive HUD -----------------------------------------------------------
# Every HUD element is created inside `hud_root`, a PRESET_FULL_RECT overlay with an
# identity transform. Each child carries its own native anchor preset, so the
# overlay adapts to any window size / phone aspect ratio without a global scale.

var hud_root: Control
var day_clock_pill: Control
var _last_viewport: Vector2 = Vector2.ZERO
## Set once the HUD root has been laid out at least once for the current viewport.
var _hud_root_ready: bool = false

func _ensure_hud_root() -> Control:
	if hud_root != null and is_instance_valid(hud_root):
		return hud_root
	hud_root = get_node_or_null("HudRoot") as Control
	if hud_root == null:
		hud_root = Control.new()
		hud_root.name = "HudRoot"
		hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(hud_root)
	hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return hud_root

## Re-layout the HUD for the current viewport.
##
## There is deliberately no custom `scale_factor` maths here any more. The HUD root
## is a plain PRESET_FULL_RECT overlay that fills the viewport at scale 1, and every
## panel places itself with a native anchor preset, so Godot's anchor solver owns the
## layout. That keeps the bars glued to the real screen edges at 1280x720 on desktop
## and at any phone aspect ratio, and it removes the scale/resize feedback loop that
## used to drag the whole HUD off screen.
func apply_responsive_hud() -> void:
	if not is_inside_tree():
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return
	if vp == _last_viewport and _hud_root_ready:
		return
	_last_viewport = vp

	var root: Control = _ensure_hud_root()
	if root == null:
		return

	# Identity transform: unscaled, edge-to-edge. `_ensure_hud_root()` already sets
	# PRESET_FULL_RECT; the offsets are cleared so nothing inherited can shrink it.
	root.size = vp
	root.scale = Vector2.ONE
	root.position = Vector2.ZERO
	root.offset_left = 0.0
	root.offset_top = 0.0
	root.offset_right = 0.0
	root.offset_bottom = 0.0

	_apply_hud_anchors(vp)
	_hud_root_ready = true

## Native anchor presets, one group per HUD panel. Only the intrinsic widths are
## clamped to the viewport; nothing is scaled or offset by a synthetic factor.
func _apply_hud_anchors(ui_size: Vector2) -> void:
	var margin: float = 12.0
	var ultra_narrow: bool = ui_size.x < 640.0
	var short_screen: bool = ui_size.y < 500.0
	var tight_landscape: bool = short_screen and ui_size.x >= 740.0
	var compact_header: bool = ultra_narrow or tight_landscape
	var stacked: bool = ui_size.x < 1180.0 and not tight_landscape
	var top_height: float = (128.0 if short_screen else 140.0) if stacked else 76.0
	var resource_width: float = minf(345.0 if tight_landscape else 540.0, ui_size.x - 24.0)
	var profile_width: float = (176.0 if ui_size.x < 390.0 or tight_landscape else 190.0) if compact_header else 280.0
	var utility_width: float = 148.0 if compact_header else 176.0
	top_hud_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_hud_bar.offset_left = margin
	top_hud_bar.offset_right = -margin
	top_hud_bar.offset_top = margin
	top_hud_bar.offset_bottom = margin + top_height
	_profile_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_profile_panel.offset_right = profile_width
	_profile_panel.offset_bottom = 64 if short_screen else 68
	# Profile portrait and status button remain touchable on narrow phones.
	commander_label.add_theme_font_size_override("font_size", 9 if ui_size.x < 390 or tight_landscape else (10 if ultra_narrow else 14))
	commander_level_label.add_theme_font_size_override("font_size", 9 if compact_header else 11)
	var profile_row: HBoxContainer = _profile_panel.get_child(0).get_child(0) as HBoxContainer
	var avatar_column: VBoxContainer = profile_row.get_child(0) as VBoxContainer
	(avatar_column.get_child(0) as TextureRect).custom_minimum_size = Vector2(24 if ui_size.x < 390 or tight_landscape else 32, 38) if compact_header else Vector2(40, 40)
	(avatar_column.get_child(1) as ProgressBar).custom_minimum_size.x = 24 if compact_header else 40
	_profile_panel.tooltip_text = "Commander level reflects Town Hall level"
	_utility_row.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_utility_row.offset_left = -utility_width
	_utility_row.offset_bottom = 68
	_utility_row.add_theme_constant_override("separation", 6 if compact_header else 8)
	for column in _utility_row.get_children():
		(column.get_child(0) as Button).add_theme_constant_override("icon_max_width", 24 if compact_header else 28)
		(column.get_child(1) as Label).add_theme_font_size_override("font_size", 8 if compact_header else 9)
	_resource_center.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_resource_center.offset_left = -resource_width * 0.5
	_resource_center.offset_right = resource_width * 0.5
	_resource_center.offset_top = (70 if short_screen else 78) if stacked else 4
	_resource_center.offset_bottom = (126 if short_screen else 138) if stacked else 64
	_resource_center.add_theme_constant_override("separation", 6 if compact_header else 10)
	for pill in _resource_pills:
		pill.custom_minimum_size.x = (resource_width - (6 if compact_header else 10)) / 2.0
		var row: HBoxContainer = pill.get_child(0).get_child(0) as HBoxContainer
		(row.get_child(0) as TextureRect).custom_minimum_size = Vector2(16 if tight_landscape or ui_size.x < 390 else 18, 24) if compact_header else Vector2(28, 28)
		(row.get_child(1) as Label).add_theme_font_size_override("font_size", 10 if ui_size.x < 390 else (11 if tight_landscape else (12 if ultra_narrow else 17)))
		row.add_theme_constant_override("separation", 2 if compact_header else 6)

	var stack_top: float = margin + top_height + (8 if short_screen else 16)
	var side_w: float = 112.0 if ultra_narrow else 156.0
	var action_h: float = 44.0 if short_screen or ultra_narrow else 56.0
	_left_action_stack.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_left_action_stack.offset_left = margin
	_left_action_stack.offset_right = margin + side_w
	_left_action_stack.offset_top = stack_top
	_left_action_stack.offset_bottom = stack_top + 3 * action_h + 40
	for child in _left_action_stack.get_children():
		var button: Button = child as Button
		button.custom_minimum_size = Vector2(side_w, action_h)
		button.add_theme_font_size_override("font_size", 11 if ultra_narrow else 15)
		button.add_theme_constant_override("icon_max_width", 20 if ultra_narrow else 30)
		_tune_hud_button(button, 12, 6)

	# Tracker on the opposite edge. Its entire rectangle clears both action rail
	# and bottom dock, including stacked-resource layouts and portrait phones.
	var quest_width: float = minf(320, ui_size.x - side_w - 3 * margin)
	quest_card.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	quest_card.offset_left = -quest_width - margin
	quest_card.offset_right = -margin
	quest_card.offset_top = stack_top
	quest_card.offset_bottom = stack_top + (104 if ultra_narrow else 112)
	quest_title_label.add_theme_font_size_override("font_size", 10 if ultra_narrow else 12)
	quest_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	quest_progress_label.add_theme_font_size_override("font_size", 11 if ultra_narrow else 13)

	var nav_height: float = 72.0 if short_screen else 80.0
	bottom_nav_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var arena_size: float = 68.0 if short_screen or ultra_narrow else 88.0
	var small_size: float = 54.0 if short_screen or ultra_narrow else 64.0
	_corner_arena_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_corner_arena_button.offset_left = -margin - arena_size
	_corner_arena_button.offset_right = -margin
	_corner_arena_button.offset_top = -margin - arena_size
	_corner_arena_button.offset_bottom = -margin
	_corner_shop_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_corner_shop_button.offset_left = -margin - small_size - (arena_size - small_size) * 0.5
	_corner_shop_button.offset_right = -margin - (arena_size - small_size) * 0.5
	_corner_shop_button.offset_top = -margin - arena_size - small_size - 8
	_corner_shop_button.offset_bottom = -margin - arena_size - 8
	_corner_menu_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_corner_menu_button.offset_left = margin
	_corner_menu_button.offset_right = margin + small_size
	_corner_menu_button.offset_top = -margin - small_size
	_corner_menu_button.offset_bottom = -margin
	_corner_menu_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_corner_menu_panel.offset_left = margin
	_corner_menu_panel.offset_right = minf(ui_size.x - margin, 310.0)
	_corner_menu_panel.offset_bottom = -margin - small_size - 8
	_corner_menu_panel.offset_top = maxf(-ui_size.y + margin, _corner_menu_panel.offset_bottom - 470.0)

	if is_instance_valid(_placement_cancel_button):
		_placement_cancel_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		_placement_cancel_button.offset_left = -120.0
		_placement_cancel_button.offset_right = 120.0
		_placement_cancel_button.offset_bottom = -nav_height - 20.0
		_placement_cancel_button.offset_top = -nav_height - 68.0
	if is_instance_valid(_placement_spacing_label):
		_placement_spacing_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		_placement_spacing_label.offset_left = -240.0
		_placement_spacing_label.offset_right = 240.0
		_placement_spacing_label.offset_bottom = -nav_height - 72.0
		_placement_spacing_label.offset_top = -nav_height - 98.0

	# Details is a scrollable overlay so no existing status/action disappears.
	_hud_details.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_hud_details.offset_left = margin
	_hud_details.offset_right = minf(ui_size.x - margin, 340)
	_hud_details.offset_top = margin + 72
	_hud_details.offset_bottom = ui_size.y - nav_height - 32

	# --- Toast banner: centred above the nav bar (PRESET_CENTER_BOTTOM).
	if toast_panel != null and is_instance_valid(toast_panel):
		var toast_w: float = minf(ui_size.x - 24, clampf(ui_size.x * 0.36, 280.0, 440.0))
		toast_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		toast_panel.offset_left = -toast_w * 0.5
		toast_panel.offset_right = toast_w * 0.5
		toast_panel.offset_top = -nav_height - 72.0
		toast_panel.offset_bottom = -nav_height - 24.0

	# --- Mailbox / attack menus: centred popups (PRESET_CENTER).
	if mailbox_popup != null and is_instance_valid(mailbox_popup):
		var mw: float = clampf(ui_size.x - 60.0, 300.0, 560.0)
		var mh: float = clampf(ui_size.y - 80.0, 240.0, 360.0)
		mailbox_popup.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		mailbox_popup.offset_left = -mw * 0.5
		mailbox_popup.offset_right = mw * 0.5
		mailbox_popup.offset_top = -mh * 0.5
		mailbox_popup.offset_bottom = mh * 0.5
	if attack_menu_popup != null and is_instance_valid(attack_menu_popup):
		attack_menu_popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# --- PvP scout banner: centred under the top bar (PRESET_CENTER_TOP).
	if pvp_scout_banner != null and is_instance_valid(pvp_scout_banner):
		var bw: float = clampf(ui_size.x - 60.0, 320.0, 620.0)
		pvp_scout_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		pvp_scout_banner.offset_left = -bw * 0.5
		pvp_scout_banner.offset_right = bw * 0.5
		pvp_scout_banner.offset_top = top_height + 20
		pvp_scout_banner.offset_bottom = top_height + 126

	# Building actions sit above the bottom navigation, centered on the viewport.
	var bip: BuildingInfoPanel = get_node_or_null("BuildingInfoPanel") as BuildingInfoPanel
	if bip and is_instance_valid(bip):
		bip.layout_for_viewport(ui_size, nav_height)

## Per-instance content tuning only; the global theme/Main Menu are untouched.
func _tune_hud_button(button: Button, pad_h: float, pad_v: float) -> void:
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var plate: StyleBox = button.get_theme_stylebox(state).duplicate() as StyleBox
		plate.content_margin_left = pad_h
		plate.content_margin_right = pad_h
		plate.content_margin_top = pad_v
		plate.content_margin_bottom = pad_v
		button.add_theme_stylebox_override(state, plate)

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and is_instance_valid(attack_menu_popup) and (attack_menu_popup.visible or _battle_transition_active):
		_close_battle_menu()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and is_instance_valid(_corner_menu_panel) and _corner_menu_panel.visible:
		_corner_menu_panel.hide()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and is_instance_valid(_hud_details) and _hud_details.visible:
		_hud_details.hide()
		get_viewport().set_input_as_handled()
