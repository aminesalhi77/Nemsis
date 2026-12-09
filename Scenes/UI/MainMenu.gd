extends Control
class_name MainMenu

## Main menu.
##
## The screen is built around the key art (`MainMenu_KeyArt.png`): mutants flank
## the frame and face inward, the referee holds the centre, the colosseum sits
## behind them. That means the middle of the image must stay readable, so the
## interactive column is pushed to the LEFT edge and the logo sits above it.
## On a narrow / portrait-ish viewport the column becomes a full-width bottom
## stack instead, because a left rail would eat the referee.

signal play_requested()

## Panel the world map should raise once it finishes loading ("roster"/"shop"/"").
## Static because the menu scene is freed before the hub exists.
static var pending_panel: String = ""

const UIManagerScript = preload("res://UIManager.gd")
const UIResponsiveScript = preload("res://Scripts/UI/UIResponsive.gd")
const ConfirmDialogScript = preload("res://Scenes/UI/ConfirmationDialog.gd")

const KEY_ART_PATH: String = "res://Assets/UI/Theme/MainMenu_KeyArt.png"
## Rim-despilled version of the wordmark: the raw AI export carries a black box
## and a magenta halo that reads as a smudge over painted art.
const LOGO_CLEAN_PATH: String = "res://Assets/UI/Theme/NEMSIS_Logo_Clean.png"
const SETTINGS_SCENE_PATH: String = "res://Scenes/UI/SettingsMenu.tscn"

const MENU_ENTRANCE_TIME: float = 0.55

@onready var background_rect: TextureRect = get_node_or_null("Background") as TextureRect
@onready var logo_art: TextureRect = get_node_or_null("Hand/TitleBlock/LogoArt") as TextureRect
@onready var title_label: Label = get_node_or_null("Hand/TitleBlock/TitleLabel") as Label
@onready var subtitle_label: Label = get_node_or_null("Hand/TitleBlock/SubtitleLabel") as Label
@onready var hand: Control = get_node_or_null("Hand") as Control
@onready var play_button: Button = get_node_or_null("Hand/BottomRail/PlayButton") as Button
@onready var settings_button: Button = get_node_or_null("Hand/TopBar/UtilityRow/SettingsButton") as Button
@onready var credits_button: Button = get_node_or_null("Hand/TopBar/UtilityRow/CreditsButton") as Button
@onready var quit_button: Button = get_node_or_null("Hand/TopBar/UtilityRow/QuitButton") as Button
@onready var campaign_button: Button = get_node_or_null("Hand/BottomRail/NavStrip/NavRow/CampaignButton") as Button
@onready var arena_button: Button = get_node_or_null("Hand/BottomRail/NavStrip/NavRow/ArenaButton") as Button
@onready var roster_button: Button = get_node_or_null("Hand/BottomRail/NavStrip/NavRow/RosterButton") as Button
@onready var player_plate: PanelContainer = get_node_or_null("Hand/TopBar/PlayerPlate") as PanelContainer
@onready var avatar_rect: TextureRect = get_node_or_null("Hand/TopBar/PlayerPlate/PlayerRow/Avatar") as TextureRect
@onready var commander_label: Label = get_node_or_null("Hand/TopBar/PlayerPlate/PlayerRow/PlayerInfo/CommanderLabel") as Label
@onready var level_label: Label = get_node_or_null("Hand/TopBar/PlayerPlate/PlayerRow/PlayerInfo/LevelLabel") as Label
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
var _pan_tween: Tween = null
var _logo_tween: Tween = null
var _settings_layer: Node = null
var _menu_buttons: Array[Button] = []
var _focus_index: int = 0
var _art_size: Vector2 = Vector2(1920.0, 1080.0)
var _bg_home: Vector2 = Vector2.ZERO
var _intro_played: bool = false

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
		UIManagerScript.style_close_button(close_credits_button, Vector2(180, 44), "Close Credits")
		close_credits_button.pressed.connect(func(): credits_overlay.visible = false)
	if credits_overlay:
		var credits_panel: Control = credits_overlay.get_node_or_null("CenterContainer/PanelContainer") as Control
		if credits_panel:
			UIResponsiveScript.fit_panel(credits_panel, Vector2(620, 420), 18.0)

	_layout_for_viewport()
	get_viewport().size_changed.connect(_layout_for_viewport)

	if SettingsManager:
		SettingsManager.changed.connect(_on_settings_changed)
	_on_settings_changed()

	_play_entrance()

# --- presentation -------------------------------------------------------------

func _setup_background() -> void:
	if background_rect == null:
		return
	# Anchors are dropped on purpose: the key art is fitted by hand in
	# `_fit_background()` so a tall phone crops the sky instead of the referee.
	background_rect.set_anchors_preset(Control.PRESET_TOP_LEFT)
	background_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background_rect.stretch_mode = TextureRect.STRETCH_SCALE
	background_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not background_rect.texture and ResourceLoader.exists(KEY_ART_PATH):
		background_rect.texture = load(KEY_ART_PATH) as Texture2D
	if background_rect.texture:
		_art_size = Vector2(background_rect.texture.get_size())
	_start_slow_pan_tween()

## Cover-fits the key art into the viewport, biasing the crop downward so the
## referee's disc and the arena floor stay on screen when a wide phone chops the
## top and bottom of a 16:9 painting.
func _fit_background() -> void:
	if background_rect == null or _art_size.x <= 0.0:
		return
	var vp: Vector2 = UIResponsiveScript.viewport_size()
	var cover: float = maxf(vp.x / _art_size.x, vp.y / _art_size.y)
	# `draw_size`, not `draw`: a local named `draw` shadows Control._draw().
	var draw_size: Vector2 = _art_size * cover
	# Vertical bias: 0.5 keeps the middle, >0.5 keeps more of the bottom.
	var vertical_bias: float = 0.62 if draw_size.y > vp.y else 0.5
	_bg_home = Vector2((vp.x - draw_size.x) * 0.5, (vp.y - draw_size.y) * vertical_bias)
	background_rect.size = draw_size
	background_rect.position = _bg_home

## A soft left-edge scrim keeps the button rail readable over the painted crowd
## without drawing a hard rectangle on top of the art. Built at runtime with
## GradientTexture2D so there is no extra art file and no visible band.
func _setup_scrim() -> void:
	if left_scrim == null:
		return
	var grad := Gradient.new()
	grad.set_color(0, Color(0.04, 0.025, 0.09, 0.58))
	grad.set_color(1, Color(0.04, 0.025, 0.09, 0.0))
	grad.add_point(0.45, Color(0.04, 0.025, 0.09, 0.20))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 256
	tex.height = 8
	tex.fill_from = Vector2(0.0, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	left_scrim.texture = tex
	left_scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	left_scrim.stretch_mode = TextureRect.STRETCH_SCALE
	left_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Same idea rotated 90 degrees, for the stacked layout on short screens.
	if bottom_scrim:
		var vgrad := Gradient.new()
		vgrad.set_color(0, Color(0.04, 0.025, 0.09, 0.0))
		vgrad.set_color(1, Color(0.04, 0.025, 0.09, 0.86))
		vgrad.add_point(0.62, Color(0.04, 0.025, 0.09, 0.42))
		var vtex := GradientTexture2D.new()
		vtex.gradient = vgrad
		vtex.width = 8
		vtex.height = 256
		vtex.fill_from = Vector2(0.5, 0.0)
		vtex.fill_to = Vector2(0.5, 1.0)
		bottom_scrim.texture = vtex
		bottom_scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bottom_scrim.stretch_mode = TextureRect.STRETCH_SCALE
		bottom_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE

## Skins the reference chrome: gold hero plate for PLAY, the shared dark pill for
## the three destinations and the utility cluster, the nav strip behind the row,
## and the player plate behind the commander line.
func _style_menu_chrome() -> void:
	if play_button:
		UIManagerScript.style_gold_button(play_button)
	for b in [campaign_button, arena_button, roster_button]:
		if b:
			UIManagerScript.style_themed_button(b)
	# The utility cluster is small and sits over the arena floodlights, so it gets
	# an opaque flat plate instead of the 9-slice button art.
	for b in [settings_button, credits_button, quit_button]:
		if b:
			UIManagerScript.style_small_chrome_button(b)
	if nav_strip:
		var nav_sb: StyleBox = UIManagerScript.create_nav_stylebox()
		if nav_sb != null:
			# The strip's art already draws a thick gold rim; shrinking the
			# stylebox content margin gives the three plates room inside it.
			nav_sb.content_margin_top = 2.0
			nav_sb.content_margin_bottom = 2.0
			nav_sb.content_margin_left = 10.0
			nav_sb.content_margin_right = 10.0
			nav_strip.add_theme_stylebox_override("panel", nav_sb)
	if player_plate:
		var plate_sb: StyleBox = UIManagerScript.create_side_panel_stylebox()
		if plate_sb != null:
			player_plate.add_theme_stylebox_override("panel", plate_sb)
	if avatar_rect:
		# The commander portrait is optional art; a flat gem disc reads fine when
		# the painted frame is the only thing shipped.
		var portrait_path: String = "res://Assets/UI/Theme/UI_Portrait_Frame.png"
		if ResourceLoader.exists(portrait_path):
			avatar_rect.texture = load(portrait_path) as Texture2D
		avatar_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		avatar_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if commander_label:
		commander_label.text = "COMMANDER"
	if level_label:
		var th: int = 1
		if GameManager.has_method("get_town_hall_level"):
			th = maxi(1, int(GameManager.get_town_hall_level()))
		level_label.text = "Town Hall Lv.%d" % th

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
	var vp: Vector2 = UIResponsiveScript.viewport_size()
	var wide: bool = UIResponsiveScript.is_wide(vp)
	# The wordmark is centred and horizontal now, so its width is bounded by the
	# screen and its height by how much room the PLAY rail leaves above it.
	var ceiling: float = minf(vp.x * 0.52, 430.0)
	var width: float = clampf(vp.x * 0.42, 220.0, ceiling) if wide else clampf(vp.x * 0.62, 200.0, ceiling)
	var aspect: float = float(tex.get_width()) / maxf(1.0, float(tex.get_height()))
	var max_logo_h: float = vp.y * (0.20 if wide else 0.17)
	width = minf(width, max_logo_h * aspect)
	logo_art.custom_minimum_size = Vector2(width, width * float(tex.get_height()) / maxf(1.0, float(tex.get_width())))
	# Gentle breathing glow so the title is not a static sticker.
	if _logo_tween and _logo_tween.is_valid():
		_logo_tween.kill()
	_logo_tween = create_tween().set_loops()
	_logo_tween.tween_property(logo_art, "modulate", Color(1.08, 1.04, 1.10, 1.0), 2.6).set_trans(Tween.TRANS_SINE)
	_logo_tween.tween_property(logo_art, "modulate", Color.WHITE, 2.6).set_trans(Tween.TRANS_SINE)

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

## Entrance: the button rail slides in from outside the left edge while the
## logo drops a few pixels and fades up. Buttons stagger so the eye lands on PLAY.
func _play_entrance() -> void:
	if hand == null:
		return
	# The chrome rises into place as one piece, then the hero plate pops before
	# the destination strip, so the eye lands on PLAY exactly like the reference.
	var offset: Vector2 = _entrance_offset()
	hand.position = offset
	hand.modulate = Color(1, 1, 1, 0.0)
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(hand, "position", Vector2.ZERO, MENU_ENTRANCE_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(hand, "modulate", Color.WHITE, MENU_ENTRANCE_TIME * 0.8).set_trans(Tween.TRANS_SINE)

	_rise_in(title_block, 0.10)
	_rise_in(play_button, 0.34, 1.14)
	for i in range(3):
		var nav: Button = [campaign_button, arena_button, roster_button][i]
		_rise_in(nav, 0.44 + float(i) * 0.06)
	_rise_in(get_node_or_null("Hand/TopBar") as Control, 0.02)

## Fade (and optionally pop) one piece of the menu chrome.
##
## Deliberately never touches `position`: every piece here is anchor-laid-out, and
## a size change that re-runs `_layout_for_viewport()` mid-entrance would leave a
## position tween landing on a stale home and strand the node off-centre. The
## vertical movement comes from the whole `hand` slide instead.
func _rise_in(node: Control, delay: float, overshoot: float = 1.0) -> void:
	if node == null:
		return
	node.modulate = Color(1, 1, 1, 0)
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_interval(delay)
	tw.tween_property(node, "modulate", Color.WHITE, 0.30).set_trans(Tween.TRANS_SINE)
	if not is_equal_approx(overshoot, 1.0):
		# pivot is a ratio of size, so it stays correct through a later re-layout.
		node.pivot_offset = node.size * 0.5
		node.scale = Vector2(0.92, 0.92)
		var pop: Tween = create_tween()
		pop.tween_interval(delay)
		pop.tween_property(node, "scale", Vector2(overshoot, overshoot), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pop.tween_property(node, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_SINE)

func _entrance_offset() -> Vector2:
	# The chrome now hangs off the top and bottom edges, so it settles upward.
	return Vector2(0, 44.0)

func _start_slow_pan_tween() -> void:
	if background_rect == null or not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree() or background_rect == null:
		return
	_fit_background()
	# Over-scale a touch so the ±14px drift never exposes an edge.
	background_rect.pivot_offset = background_rect.size * 0.5
	var drift: Vector2 = Vector2(12.0, 5.0)
	if not _intro_played:
		# Entrance beat: the arena eases out of a closer shot, so arriving on the
		# menu feels like the camera pulling back rather than a static wallpaper.
		_intro_played = true
		background_rect.scale = Vector2(1.12, 1.12)
		var intro: Tween = create_tween()
		intro.tween_property(background_rect, "scale", Vector2(1.03, 1.03), 1.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		background_rect.scale = Vector2(1.03, 1.03)
	background_rect.position = _bg_home - drift
	if _pan_tween and _pan_tween.is_valid():
		_pan_tween.kill()
	_pan_tween = create_tween().set_loops()
	_pan_tween.tween_property(background_rect, "position", _bg_home + drift, 11.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pan_tween.tween_property(background_rect, "position", _bg_home - drift, 11.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

# --- responsive layout --------------------------------------------------------

func _layout_for_viewport() -> void:
	var vp: Vector2 = UIResponsiveScript.viewport_size()
	var wide: bool = UIResponsiveScript.is_wide(vp)
	_fit_background()
	if SettingsManager == null or SettingsManager.menu_fx:
		_start_slow_pan_tween()
	if left_scrim:
		# The rail is horizontal now, so the heavy scrim belongs at the bottom.
		left_scrim.visible = false
	if bottom_scrim:
		bottom_scrim.visible = true
		bottom_scrim.offset_top = -minf(vp.y * 0.62, 430.0)
	if version_label:
		version_label.visible = wide
	if hand == null:
		return
	hand.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_apply_logo()
	_layout_top_bar(vp, wide)
	_layout_title(vp, wide)
	_layout_bottom_rail(vp, wide)

## Player plate hugs the top-left corner, utility cluster the top-right.
func _layout_top_bar(vp: Vector2, wide: bool) -> void:
	var compact: bool = vp.y < 420.0
	var plate_h: float = 46.0 if compact else 58.0
	if player_plate:
		player_plate.offset_left = 14.0
		player_plate.offset_right = 14.0 + clampf(vp.x * 0.26, 190.0, 236.0)
		player_plate.offset_top = -plate_h * 0.5
		player_plate.offset_bottom = plate_h * 0.5
	if avatar_rect:
		var av: float = plate_h - 12.0
		avatar_rect.custom_minimum_size = Vector2(av, av)
	if commander_label:
		commander_label.add_theme_font_size_override("font_size", 13 if compact else 15)
	if level_label:
		level_label.add_theme_font_size_override("font_size", 11 if compact else 12)

	var utility_h: float = 38.0 if compact else 42.0
	var utility_w: float = 0.0
	for b in [settings_button, credits_button, quit_button]:
		if b == null:
			continue
		b.custom_minimum_size.y = utility_h
		# Fit the plate to the label using the theme's own font metrics, so the
		# text can never overflow the 1px gold rim. `get_theme_font` needs the
		# button in the tree, which _ready guarantees.
		var label_px: int = 13 if compact else 14
		b.add_theme_font_size_override("font_size", label_px)
		var text_w: float = b.text.length() * label_px * 0.62  # only if no font
		var f: Font = b.get_theme_font("font")
		if f:
			text_w = f.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label_px).x
		b.custom_minimum_size.x = maxf(b.custom_minimum_size.x, ceilf(text_w) + 30.0)
		utility_w += b.custom_minimum_size.x + 10.0
	if not settings_button and not credits_button and not quit_button:
		return
	var row: HBoxContainer = get_node_or_null("Hand/TopBar/UtilityRow") as HBoxContainer
	if row:
		row.offset_right = -14.0
		row.offset_left = -14.0 - maxf(utility_w - 10.0, 0.0)
		row.offset_top = -utility_h * 0.5
		row.offset_bottom = utility_h * 0.5

## Wordmark block sits centred under the top bar; it never grows tall enough to
## reach the player's hero button.
func _layout_title(vp: Vector2, wide: bool) -> void:
	if title_block == null:
		return
	var top: float = 74.0 if vp.y >= 420.0 else 62.0
	var max_h: float = vp.y * (0.30 if wide else 0.26)
	title_block.offset_left = -minf(vp.x * 0.44, 430.0)
	title_block.offset_right = minf(vp.x * 0.44, 430.0)
	title_block.offset_top = top
	title_block.offset_bottom = top + max_h
	if subtitle_label:
		subtitle_label.add_theme_font_size_override("font_size", 15 if wide else 12)

## PLAY is a wide hero plate centred above the worn nav strip, exactly like the
## reference: the primary action floats, the three destinations sit in the bar.
func _layout_bottom_rail(vp: Vector2, wide: bool) -> void:
	if bottom_rail == null:
		return
	var edge: float = 12.0 if vp.y < 460.0 else 16.0
	var play_h: float = clampf(vp.y * 0.095, 54.0, 70.0)
	var nav_h: float = clampf(vp.y * 0.115, 62.0, 88.0)
	var gap: float = 10.0
	bottom_rail.offset_bottom = -edge
	bottom_rail.offset_top = -(play_h + gap + nav_h)
	bottom_rail.offset_left = 0.0
	bottom_rail.offset_right = 0.0

	if play_button:
		var play_w: float = minf(vp.x * 0.52, 400.0)
		play_button.offset_left = -play_w * 0.5
		play_button.offset_right = play_w * 0.5
		play_button.offset_top = 0.0
		play_button.offset_bottom = play_h
		# Cap height, not font size, has to sit inside the plate: at 0.46*H the
		# ascenders touch the gold rim.
		play_button.add_theme_font_size_override("font_size", int(clampf(play_h * 0.40, 18.0, 27.0)))

	# The strip art is 9-sliced with a 14px vertical inset and 4px content
	# margins, so its usable inner band is nav_h - 2*(14+4). Buttons are sized to
	# that band and centred inside it, never to nav_h itself.
	var nav_inner_h: float = nav_h - 2.0 * (14.0 + 4.0)
	if nav_strip:
		var side: float = clampf(vp.x * 0.055, 14.0, 64.0)
		nav_strip.offset_left = side
		nav_strip.offset_right = -side
		nav_strip.offset_top = -nav_h
		nav_strip.offset_bottom = 0.0
	if nav_row_is_usable():
		var nav_font: int = int(clampf(nav_inner_h * 0.42, 13.0, 21.0))
		for b in [campaign_button, arena_button, roster_button]:
			if b == null:
				continue
			b.custom_minimum_size = Vector2(140.0, nav_inner_h)
			b.add_theme_font_size_override("font_size", nav_font)

func nav_row_is_usable() -> bool:
	return campaign_button != null or arena_button != null or roster_button != null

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
	# The slow pan is decorative too; stop it when effects are off so a low-end
	# device gets a genuinely static screen.
	if _pan_tween and _pan_tween.is_valid():
		if not fx_on:
			_pan_tween.kill()
			_fit_background()
			background_rect.position = _bg_home
			background_rect.scale = Vector2.ONE
	elif fx_on:
		_start_slow_pan_tween()
