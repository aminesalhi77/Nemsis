extends Control
class_name TitleSplash

## MGG-style opening splash: two teams squared up across the arena, the wordmark
## above them, then the menu is built behind the fade.
##
## It does not own the game's boot flow. `Main.gd` builds the menu and calls
## `play()`; when the splash finishes it removes itself and the menu is already
## there. That way any input can skip it and the player never lands on a black
## screen if something goes wrong.

signal finished()

const UIManagerScript = preload("res://UIManager.gd")
const UIResponsiveScript = preload("res://Scripts/UI/UIResponsive.gd")

const ART_PATH: String = "res://Assets/UI/Theme/TitleSplash_Teams.png"
const LOGO_PATH: String = "res://Assets/UI/Theme/NEMSIS_Logo_Clean.png"

const HOLD_TIME: float = 1.15
const FADE_OUT_TIME: float = 0.85

@onready var art: TextureRect = get_node_or_null("Art") as TextureRect
@onready var logo: TextureRect = get_node_or_null("Logo") as TextureRect
@onready var tagline: Label = get_node_or_null("Tagline") as Label
@onready var prompt: Label = get_node_or_null("Prompt") as Label
@onready var flash: ColorRect = get_node_or_null("Flash") as ColorRect

var _skippable: bool = false
var _done: bool = false
var _art_size: Vector2 = Vector2(1920.0, 1080.0)
var _art_home: Vector2 = Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	if art and ResourceLoader.exists(ART_PATH):
		art.texture = load(ART_PATH) as Texture2D
		if art.texture:
			_art_size = Vector2(art.texture.get_size())
	if logo and ResourceLoader.exists(LOGO_PATH):
		logo.texture = load(LOGO_PATH) as Texture2D
	if tagline:
		tagline.add_theme_color_override("font_color", Color("9fd7ff"))
		tagline.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		tagline.add_theme_constant_override("shadow_offset_x", 2)
		tagline.add_theme_constant_override("shadow_offset_y", 2)
	if prompt:
		prompt.modulate.a = 0.0
	resized.connect(_fit_art)
	get_viewport().size_changed.connect(_fit_art)
	_fit_art()

## Cover-fit with the horizon held: a wide phone crops the sky and the floor,
## never the two front ranks.
func _fit_art() -> void:
	if art == null or _art_size.x <= 0.0:
		return
	var vp: Vector2 = UIResponsiveScript.viewport_size()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = vp
	var cover: float = maxf(vp.x / _art_size.x, vp.y / _art_size.y)
	# `draw_size`, not `draw`: a local named `draw` shadows Control._draw().
	var draw_size: Vector2 = _art_size * cover
	_art_home = Vector2((vp.x - draw_size.x) * 0.5, (vp.y - draw_size.y) * 0.5)
	art.size = draw_size
	art.position = _art_home
	art.pivot_offset = draw_size * 0.5
	_place_text(vp)

func _place_text(vp: Vector2) -> void:
	# Logo sits in the dark band above the two front ranks, sized by the width of
	# the gap between them rather than the whole screen.
	var short_y: bool = vp.y < 440.0
	var narrow_x: bool = vp.x < 560.0
	if logo:
		var lw: float = clampf(vp.x * (0.64 if narrow_x else 0.34), 190.0, 560.0)
		var lh: float = lw * (_art_logo_aspect())
		var max_lh: float = vp.y * (0.20 if short_y else 0.24)
		if lh > max_lh:
			lh = max_lh
			lw = lh / maxf(0.1, _art_logo_aspect())
		logo.size = Vector2(lw, lh)
		logo.position = Vector2((vp.x - lw) * 0.5, vp.y * (0.08 if short_y else 0.12))
	if tagline:
		tagline.add_theme_font_size_override("font_size", 13 if narrow_x or short_y else 16)
		tagline.size = Vector2(vp.x * 0.88, 28.0)
		tagline.position = Vector2(vp.x * 0.06, (logo.position.y + logo.size.y + 4.0) if logo else vp.y * 0.26)
	if prompt:
		prompt.add_theme_font_size_override("font_size", 13 if narrow_x or short_y else 15)
		prompt.size = Vector2(vp.x * 0.88, 26.0)
		prompt.position = Vector2(vp.x * 0.06, vp.y - (38.0 if short_y else 56.0))
	if flash:
		flash.size = vp

func _art_logo_aspect() -> float:
	if logo == null or logo.texture == null:
		return 0.47
	var tex: Texture2D = logo.texture
	return float(tex.get_height()) / maxf(1.0, float(tex.get_width()))

## Runs the whole beat, then removes itself. Safe to call once.
func play(min_duration: float = 2.6) -> void:
	if _done:
		return
	var tw: Tween = create_tween().set_parallel(true)

	# 1. The arena pushes in slightly while the wordmark settles.
	if art:
		art.scale = Vector2(1.06, 1.06)
		tw.tween_property(art, "scale", Vector2(1.0, 1.0), min_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if logo:
		logo.pivot_offset = logo.size * 0.5
		logo.modulate = Color(1, 1, 1, 0)
		logo.scale = Vector2(0.88, 0.88)
		var ltw: Tween = create_tween().set_parallel(true)
		ltw.tween_property(logo, "modulate", Color.WHITE, 0.45).set_trans(Tween.TRANS_SINE)
		ltw.tween_property(logo, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if tagline:
		tagline.modulate.a = 0.0
		tw.tween_property(tagline, "modulate:a", 1.0, 0.5).set_delay(0.3)

	await get_tree().create_timer(0.35).timeout
	_skippable = true
	if prompt:
		var pt: Tween = create_tween()
		pt.tween_property(prompt, "modulate:a", 0.75, 0.4)
		pt.set_loops()

	await get_tree().create_timer(maxf(0.4, min_duration - 0.35)).timeout
	if _done:
		return
	await _fade_out()

func _fade_out() -> void:
	if _done:
		return
	_done = true
	var out: Tween = create_tween().set_parallel(true)
	out.tween_property(self, "modulate:a", 0.0, FADE_OUT_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if art:
		out.tween_property(art, "scale", Vector2(1.04, 1.04), FADE_OUT_TIME).set_trans(Tween.TRANS_SINE)
	await out.finished
	finished.emit()
	queue_free()

## Any click / tap / key after the first beat skips straight to the menu.
func _gui_input(event: InputEvent) -> void:
	if not _skippable:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		accept_event()
		_fade_out()
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		accept_event()
		_fade_out()

func _unhandled_input(event: InputEvent) -> void:
	if not _skippable:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_fade_out()
