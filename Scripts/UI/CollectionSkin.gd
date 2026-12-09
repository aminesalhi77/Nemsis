extends RefCounted
## Local presentation helpers for the roster and codex; no inventory mutations.
const ART: String = "res://Assets/UI/Collection/"
const UI = preload("res://UIManager.gd")
static var _bounds_cache: Dictionary = {}

static func label(text: String, size: int = 18, color: Color = Color("dce5ef"), bold: bool = false) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	if bold:
		node.add_theme_font_override("font", load(UI.GAME_FONT_BOLD_PATH) as Font)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node

static func image(path: String, minimum: Vector2 = Vector2.ZERO) -> TextureRect:
	var node := TextureRect.new()
	node.texture = load(path) as Texture2D
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.custom_minimum_size = minimum
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node

static func slate(padding: float = 16.0) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = load(ART + "UI_Detail_Slate_Panel.png") as Texture2D
	box.texture_margin_left = 18.0
	box.texture_margin_right = 18.0
	box.texture_margin_top = 18.0
	box.texture_margin_bottom = 18.0
	box.content_margin_left = padding
	box.content_margin_right = padding
	box.content_margin_top = padding
	box.content_margin_bottom = padding
	return box

static func frame(rarity: String) -> Texture2D:
	var safe: String = rarity if rarity in ["Common", "Rare", "Epic", "Legendary"] else "Common"
	return load(ART + "UI_Card_Frame_%s.png" % safe) as Texture2D

static func button(text: String, primary: bool = false) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = Vector2(0, 48)
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.add_theme_font_size_override("font_size", 15)
	node.add_theme_font_override("font", load(UI.GAME_FONT_BOLD_PATH) as Font)
	if primary:
		UI.style_gold_button(node)
	else:
		UI.style_themed_button(node)
	# Compact local chamfer skin: the menu's pointed PLAY plaque wastes footer width.
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box: StyleBoxTexture = node.get_theme_stylebox(state).duplicate() as StyleBoxTexture
		if primary:
			box.texture = UI._load_scaled_ui_tex("res://Assets/UI/Combat/UI_Button_Strike.png", 56)
			box.texture_margin_left = 14
			box.texture_margin_right = 14
			box.texture_margin_top = 12
			box.texture_margin_bottom = 12
		box.content_margin_left = 16 if primary else 14
		box.content_margin_right = 16 if primary else 14
		node.add_theme_stylebox_override(state, box)
	node.size_flags_stretch_ratio = 1.2 if primary else 1.0
	node.add_theme_constant_override("outline_size", 2)
	# Labels wrap inside the content margins on short/narrow viewports.
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return node

## Union of visible content over ALL idle frames, so animation never jitters.
## Handles both alpha-baked and legacy black-backed sprite sheets.
static func idle_bounds(sheet: Texture2D) -> Rect2:
	var key: String = sheet.resource_path
	if _bounds_cache.has(key):
		return _bounds_cache[key]
	var fw: int = int(sheet.get_width() / 4.0)
	var fh: int = int(sheet.get_height() / 2.0)
	var result := Rect2(0, 0, fw, fh)
	var img: Image = sheet.get_image()
	if img == null or img.is_empty():
		return result
	if img.is_compressed() and img.decompress() != OK:
		return result
	# Downsample for a bounded one-time CPU scan; retain generous safety padding.
	img.resize(256, 128, Image.INTERPOLATE_NEAREST)
	var lo := Vector2i(64, 64)
	var hi := Vector2i(-1, -1)
	for y in range(128):
		for x in range(256):
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.15 and maxf(c.r, maxf(c.g, c.b)) > 0.09:
				lo = lo.min(Vector2i(x % 64, y % 64))
				hi = hi.max(Vector2i(x % 64, y % 64))
	if hi.x >= lo.x:
		lo = (lo - Vector2i(2, 2)).max(Vector2i.ZERO)
		hi = (hi + Vector2i(3, 3)).min(Vector2i(64, 64))
		result = Rect2(Vector2(lo) * Vector2(fw, fh) / 64.0, Vector2(hi - lo) * Vector2(fw, fh) / 64.0)
	_bounds_cache[key] = result
	return result
