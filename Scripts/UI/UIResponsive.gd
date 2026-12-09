extends RefCounted
class_name UIResponsive

## Small helpers so every screen (4:3 tablet, 16:9 laptop, 20:9 phone) lays out
## without clipping. Screens are authored at a 1280x720 reference; these helpers
## scale that reference to the live viewport and keep panels inside it.

const DESIGN_SIZE: Vector2 = Vector2(1280.0, 720.0)
const MIN_SCALE: float = 0.55
const MAX_SCALE: float = 1.35

## Uniform "fit inside" factor for the design resolution.
static func design_scale(vp: Vector2 = Vector2.ZERO) -> float:
	var size: Vector2 = vp
	if size.x <= 0.0 or size.y <= 0.0:
		size = _viewport_size()
	var scale: float = minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	return clampf(scale, MIN_SCALE, MAX_SCALE)

## Fits a fixed-size panel inside the viewport, shrinking only when it must.
## Returns the resulting size so callers can lay out children against it.
static func fit_panel(panel: Control, desired: Vector2, margin: float = 24.0) -> Vector2:
	if panel == null:
		return desired
	var vp: Vector2 = _viewport_size()
	var avail: Vector2 = Vector2(maxf(120.0, vp.x - margin * 2.0), maxf(120.0, vp.y - margin * 2.0))
	var size: Vector2 = Vector2(minf(desired.x, avail.x), minf(desired.y, avail.y))
	panel.custom_minimum_size = size
	panel.size = size
	var parent_node: Node = panel.get_parent()
	if not (parent_node is Container):
		panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		panel.offset_left = -size.x * 0.5
		panel.offset_right = size.x * 0.5
		panel.offset_top = -size.y * 0.5
		panel.offset_bottom = size.y * 0.5
	return size

## True when the panel is wide enough for a two-column layout.
static func is_wide(vp: Vector2 = Vector2.ZERO) -> bool:
	var size: Vector2 = vp if vp.x > 0.0 else _viewport_size()
	return size.x >= 900.0

## Public accessor (same value `_viewport_size()` returns internally).
static func viewport_size() -> Vector2:
	return _viewport_size()

static func _viewport_size() -> Vector2:
	var loop: SceneTree = Engine.get_main_loop() as SceneTree
	if loop == null or loop.root == null:
		return DESIGN_SIZE
	var size: Vector2 = loop.root.get_viewport().get_visible_rect().size
	if size.x <= 0.0 or size.y <= 0.0:
		return DESIGN_SIZE
	return size
