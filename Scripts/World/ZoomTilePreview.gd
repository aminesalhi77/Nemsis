extends Node2D
## Standalone tile-rendering review. Project autoloads may still touch saves.
const Backdrop = preload("res://Scripts/World/FloatingSpaceBackdrop.gd")
const Renderer = preload("res://Scripts/World/ZoomTilePreviewRenderer.gd")
const SPACE: Texture2D = preload("res://Assets/Environment/Source/FloatingIslands/Fantasy_Space_Selected.png")
var _camera: Camera2D
var _renderer: Variant
var _status: Label

func _ready() -> void:
	var space := Backdrop.new()
	space.field_size = Vector2(2048, 2048)
	space.atmosphere_texture = SPACE
	space.extra_space_life = true
	space.z_index = -55
	add_child(space)
	_camera = Camera2D.new()
	_camera.position = Vector2(1024, 1024)
	_camera.zoom = Vector2(0.5, 0.5)
	add_child(_camera)
	_camera.make_current()
	_renderer = Renderer.new()
	_renderer.z_index = -50
	_renderer.configure(_camera)
	add_child(_renderer)
	var canvas := CanvasLayer.new()
	_status = Label.new()
	_status.position = Vector2(16, 16)
	_status.add_theme_color_override("font_color", Color.WHITE)
	_status.add_theme_color_override("font_shadow_color", Color.BLACK)
	_status.add_theme_constant_override("shadow_offset_x", 2)
	_status.add_theme_constant_override("shadow_offset_y", 2)
	canvas.add_child(_status)
	add_child(canvas)

func _process(_delta: float) -> void:
	if _status and _renderer:
		_status.text = "TILE PREVIEW | Wheel: zoom | Arrows: pan | LOD %d | load failures %d | reduced detail %s" % [_renderer.current_level, _renderer.failed_tiles, str(_renderer.quality_degraded)]

func _unhandled_input(event: InputEvent) -> void:
	if not _camera:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_camera.zoom = Vector2.ONE * minf(3.0, _camera.zoom.x * 1.15)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_camera.zoom = Vector2.ONE * maxf(0.4, _camera.zoom.x / 1.15)
	elif event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_LEFT: _camera.position.x -= 100.0
			KEY_RIGHT: _camera.position.x += 100.0
			KEY_UP: _camera.position.y -= 100.0
			KEY_DOWN: _camera.position.y += 100.0
