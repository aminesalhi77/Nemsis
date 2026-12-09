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

const UIManagerScript = preload("res://UIManager.gd")
const UIResponsiveScript = preload("res://Scripts/UI/UIResponsive.gd")
const ConfirmDialogScript = preload("res://Scenes/UI/ConfirmationDialog.gd")

const KEY_ART_PATH: String = "res://Assets/UI/Theme/MainMenu_KeyArt.png"
## Rim-despilled version of the wordmark: the raw AI export carries a black box
## and a magenta halo that reads as a smudge over painted art.
const LOGO_CLEAN_PATH: String = "res://Assets/UI/Theme/NEMSIS_Logo_Clean.png"
const SETTINGS_SCENE_PATH: String = "res://Scenes/UI/SettingsMenu.tscn"

## Layout targets, authored against the 1280x720 design baseline.
const COLUMN_WIDTH: float = 300.0
const BUTTON_HEIGHT: float = 52.0
const BUTTON_GAP: float = 12.0
const MENU_ENTRANCE_TIME: float = 0.55

@onready var background_rect: TextureRect = get_node_or_null("Background") as TextureRect
@onready var logo_art: TextureRect = get_node_or_null("Hand/Column/LogoArt") as TextureRect
@onready var title_label: Label = get_node_or_null("Hand/Column/TitleLabel") as Label
@onready var subtitle_label: Label = get_node_or_null("Hand/Column/SubtitleLabel") as Label
@onready var hand: Control = get_node_or_null("Hand") as Control
@onready var play_button: Button = get_node_or_null("Hand/Column/Buttons/PlayButton") as Button
@onready var settings_button: Button = get_node_or_null("Hand/Column/Buttons/SettingsButton") as Button
@onready var credits_button: Button = get_node_or_null("Hand/Column/Buttons/CreditsButton") as Button
@onready var quit_button: Button = get_node_or_null("Hand/Column/Buttons/QuitButton") as Button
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

	_menu_buttons = []
	for b in [play_button, settings_button, credits_button, quit_button]:
		if b != null:
			_menu_buttons.append(b)

	if play_button:
		play_button.pressed.connect(_on_play_pressed)
	if settings_button:
		settings_button.pressed.connect(_on_settings_pressed)
	if credits_button:
		credits_button.pressed.connect(_on_credits_pressed)
	if quit_button:
		quit_button.pressed.connect(_on_quit_pressed)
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
	var rail_width: float = clampf(vp.x * 0.26, 260.0, COLUMN_WIDTH) if wide else vp.x - 48.0
	var ceiling: float = minf(rail_width, 420.0 if wide else 360.0)
	var width: float = clampf(vp.x * 0.30, 200.0, ceiling) if wide else clampf(vp.x * 0.52, 200.0, ceiling)
	# Height budget first: on a 390px-tall phone a rail-width logo would push the
	# buttons off the bottom of the screen.
	var aspect: float = float(tex.get_width()) / maxf(1.0, float(tex.get_height()))
	var max_logo_h: float = vp.y * (0.24 if wide else 0.26)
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
	var offset: Vector2 = _entrance_offset()
	hand.position = offset
	hand.modulate = Color(1, 1, 1, 0.0)
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(hand, "position", Vector2.ZERO, MENU_ENTRANCE_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(hand, "modulate", Color.WHITE, MENU_ENTRANCE_TIME * 0.8).set_trans(Tween.TRANS_SINE)

	for i in range(_menu_buttons.size()):
		var b: Button = _menu_buttons[i]
		b.pivot_offset = b.size * 0.5
		b.modulate = Color(1, 1, 1, 0)
		var delay: float = MENU_ENTRANCE_TIME * 0.45 + float(i) * 0.07
		var btw: Tween = create_tween()
		btw.tween_interval(delay)
		btw.tween_property(b, "modulate", Color.WHITE, 0.22).set_trans(Tween.TRANS_SINE)

func _entrance_offset() -> Vector2:
	# Slide in from whichever edge the rail is anchored to.
	var vp: Vector2 = UIResponsiveScript.viewport_size()
	if UIResponsiveScript.is_wide(vp):
		return Vector2(-(COLUMN_WIDTH + 80.0), 0)
	return Vector2(0, 90.0)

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
		left_scrim.visible = wide
		left_scrim.offset_right = clampf(vp.x * 0.46, 380.0, 720.0)
	if bottom_scrim:
		bottom_scrim.visible = not wide
		bottom_scrim.offset_top = -minf(vp.y * 0.86, 520.0)
	if version_label:
		version_label.visible = wide
	_apply_logo()
	if hand == null:
		return
	hand.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column: VBoxContainer = hand.get_node_or_null("Column") as VBoxContainer
	var buttons: VBoxContainer = hand.get_node_or_null("Column/Buttons") as VBoxContainer
	if column == null:
		return

	column.custom_minimum_size = Vector2.ZERO
	if wide:
		# Left rail: vertically centred, hugging the left edge, clear of the art.
		column.anchor_left = 0.0
		column.anchor_right = 0.0
		column.anchor_top = 0.5
		column.anchor_bottom = 0.5
		var w: float = clampf(vp.x * 0.26, 260.0, COLUMN_WIDTH)
		column.offset_left = maxf(28.0, vp.x * 0.035)
		column.offset_right = column.offset_left + w
		column.offset_top = -column.get_combined_minimum_size().y * 0.5
		column.offset_bottom = column.get_combined_minimum_size().y * 0.5
		column.alignment = BoxContainer.ALIGNMENT_CENTER
	else:
		# Bottom stack: centred, capped in width, sat above the safe area.
		var pad: float = 24.0
		var stack_w: float = minf(vp.x - pad * 2.0, 460.0)
		column.anchor_left = 0.5
		column.anchor_right = 0.5
		column.anchor_top = 1.0
		column.anchor_bottom = 1.0
		column.offset_left = -stack_w * 0.5
		column.offset_right = stack_w * 0.5
		column.offset_bottom = -pad
		column.offset_top = -column.get_combined_minimum_size().y - pad
		column.alignment = BoxContainer.ALIGNMENT_END

	var btn_h: float = BUTTON_HEIGHT if wide else clampf(vp.y * 0.075, 44.0, 58.0)
	for b in _menu_buttons:
		b.custom_minimum_size = Vector2(0, btn_h)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", int(clampf(btn_h * 0.36, 14.0, 22.0)))
	if buttons:
		buttons.add_theme_constant_override("separation", int(BUTTON_GAP if wide else BUTTON_GAP * 0.8))

	# Re-fit once the container has solved its own minimum size.
	await get_tree().process_frame
	if column and is_instance_valid(column):
		if wide:
			var mid: float = column.size.y * 0.5
			column.offset_top = -mid
			column.offset_bottom = mid
		else:
			column.offset_top = -column.size.y - 24.0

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
