extends RefCounted
class_name ShopTheme
## StyleBox factory for the premium shop.
##
## The frame kit is authored as whole PNGs, so the numbers here are 9-slice
## patch margins measured from the source art and scaled with each card. Keep
## them in sync with the assets if the art is regenerated:
##
##   UI_Card_Frame.png   708x1165   interior insets L24 T59 R23 B27
##   UI_Nav_Dock.png     2018x414   five 213x192 slots
##   UI_Btn_Primary.png  1135x361   plate ~113 wide inside the glow padding
##   UI_Btn_Upgrade.png  1217x431
##   UI_Btn_Ghost.png    1201x379

const CARD_FRAME := "res://Assets/UI/Theme/UI_Card_Frame.png"
const BTN_PRIMARY := "res://Assets/UI/Theme/UI_Btn_Primary.png"
const BTN_UPGRADE := "res://Assets/UI/Theme/UI_Btn_Upgrade.png"
const BTN_GHOST := "res://Assets/UI/Theme/UI_Btn_Ghost.png"
const RING_GOLD := "res://Assets/UI/Theme/UI_Ring_Gold.png"
const BADGE_PLATE := "res://Assets/UI/Theme/UI_Badge_Plate.png"

# Authored sizes, used to scale patch margins to the rendered size.
const CARD_FRAME_SIZE := Vector2(708.0, 1165.0)
const BTN_PRIMARY_SIZE := Vector2(1135.0, 361.0)
const BTN_UPGRADE_SIZE := Vector2(1217.0, 431.0)
const BTN_GHOST_SIZE := Vector2(1201.0, 379.0)

# Source-pixel margins: left/top/right/bottom of the ornamental border.
const CARD_MARGIN := Vector4(26.0, 61.0, 25.0, 29.0)
# Plates are ~113x60 inside their glow padding, so the border slice is small:
# anything larger stretches the ornate corners across the whole button.
const BTN_MARGIN_PRIMARY := Vector4(54.0, 66.0, 54.0, 76.0)
const BTN_MARGIN_UPGRADE := Vector4(58.0, 74.0, 58.0, 84.0)
const BTN_MARGIN_GHOST := Vector4(56.0, 68.0, 56.0, 78.0)

const CREAM := Color("fff1ce")
const GOLD := Color("ffce5e")
const GOLD_DIM := Color("aa7a20")
const INK := Color("2e1a06")
const MUTED := Color("c6b4dc")


static func _texture(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


## Build a StyleBoxTexture whose patch margins scale with the target size so a
## single authored frame works at card sizes from phone to tablet.
static func frame_stylebox(
	path: String,
	authored: Vector2,
	margins: Vector4,
	target: Vector2
) -> StyleBox:
	var tex := _texture(path)
	if tex == null:
		return null
	var box := StyleBoxTexture.new()
	box.texture = tex
	var sx: float = target.x / maxf(authored.x, 1.0)
	var sy: float = target.y / maxf(authored.y, 1.0)
	box.texture_margin_left = margins.x * sx
	box.texture_margin_right = margins.z * sx
	box.texture_margin_top = margins.y * sy
	box.texture_margin_bottom = margins.w * sy
	box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	box.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	# Interior padding so children land inside the ornament, not under it.
	box.content_margin_left = margins.x * sx * 0.55
	box.content_margin_right = margins.z * sx * 0.55
	box.content_margin_top = margins.y * sy * 0.45
	box.content_margin_bottom = margins.w * sy * 0.45
	return box


static func card_frame(target: Vector2) -> StyleBox:
	return frame_stylebox(CARD_FRAME, CARD_FRAME_SIZE, CARD_MARGIN, target)


static func _button(
	path: String,
	authored: Vector2,
	margins: Vector4,
	target: Vector2,
	modulate: Color
) -> StyleBox:
	var box := frame_stylebox(path, authored, margins, target)
	if box == null:
		return null
	(box as StyleBoxTexture).modulate_color = modulate
	return box


static func button_primary(target: Vector2, disabled: bool = false) -> StyleBox:
	var tint := Color(0.52, 0.5, 0.58, 1.0) if disabled else Color.WHITE
	return _button(BTN_PRIMARY, BTN_PRIMARY_SIZE, BTN_MARGIN_PRIMARY, target, tint)


static func button_upgrade(target: Vector2) -> StyleBox:
	return _button(BTN_UPGRADE, BTN_UPGRADE_SIZE, BTN_MARGIN_UPGRADE, target, Color.WHITE)


static func button_ghost(target: Vector2) -> StyleBox:
	return _button(BTN_GHOST, BTN_GHOST_SIZE, BTN_MARGIN_GHOST, target, Color.WHITE)


## Flat fallback so a missing texture degrades to something readable instead of
## an invisible button.
static func flat_plate(fill: Color, border: Color, radius: int = 14) -> StyleBox:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(3)
	box.set_corner_radius_all(radius)
	box.content_margin_left = 14.0
	box.content_margin_right = 14.0
	box.content_margin_top = 8.0
	box.content_margin_bottom = 8.0
	return box


## Stylebox for the square dock slots (flat fill; the plate art supplies the
## ornament around them).
static func slot_plate(active: bool) -> StyleBox:
	if active:
		return flat_plate(Color(0.48, 0.12, 0.44, 0.92), GOLD, 10)
	return flat_plate(Color(0.10, 0.04, 0.15, 0.55), Color(0, 0, 0, 0), 10)
