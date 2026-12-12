extends Node2D
## Isolated concept renderer; not a replacement for the playable WorldMap.
## Loads only the current view's tiles; no async prefetch or transition fade.
const TILE_ROOT := "res://Assets/Environment/FloatingIslands/Zoom_Tiles_Preview"
const LOGICAL_SIZE := 2048.0
const BASE_RESOLUTION := 4096
const CORE := 512
const GUTTER := 4
const LEVEL_COUNT := 4
@export_range(1, 128, 1) var max_visible_tiles: int = 48
@export_range(0.05, 1.0, 0.05) var update_interval: float = 0.1

var _camera: Camera2D
var _tiles: Dictionary = {}
var _elapsed: float = 0.0
var current_level: int = -1
var failed_tiles: int = 0

func configure(camera: Camera2D) -> void:
	_camera = camera

func _process(delta: float) -> void:
	if not _camera:
		return
	_elapsed += delta
	if _elapsed < update_interval:
		return
	_elapsed = fmod(_elapsed, update_interval)
	_refresh_view()

func _refresh_view() -> void:
	var z: float = _camera.zoom.x
	if z <= 0.0 or not is_equal_approx(z, _camera.zoom.y) or not is_zero_approx(_camera.rotation):
		return # Preview supports uniform zoom and unrotated cameras only.
	var center: Vector2 = to_local(_camera.get_screen_center_position())
	var half: Vector2 = get_viewport_rect().size / (2.0 * z)
	var minimum := Vector2(maxf(0.0, center.x - half.x), maxf(0.0, center.y - half.y))
	var maximum := Vector2(minf(LOGICAL_SIZE, center.x + half.x), minf(LOGICAL_SIZE, center.y + half.y))
	if minimum.x >= maximum.x or minimum.y >= maximum.y:
		_clear_tiles()
		return
	# Keep at least one texel per screen pixel where possible, then cap memory.
	var level: int = clampi(int(floor(log(2.0 / z) / log(2.0))), 0, LEVEL_COUNT - 1)
	var needed: Dictionary = _visible_cells(level, minimum, maximum)
	while needed.size() > maxi(1, max_visible_tiles) and level < LEVEL_COUNT - 1:
		level += 1
		needed = _visible_cells(level, minimum, maximum)
	current_level = level
	# Free old resources before loading new ones, keeping the node count bounded.
	for key: Variant in _tiles.keys():
		if not needed.has(key):
			var old: Sprite2D = _tiles[key]
			_tiles.erase(key)
			old.free()
	failed_tiles = 0
	for key: Variant in needed:
		if _tiles.has(key):
			continue
		var cell: Vector2i = needed[key]
		var path: String = "%s/%d/%d_%d.png" % [TILE_ROOT, level, cell.x, cell.y]
		var texture: Texture2D = ResourceLoader.load(path, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
		if not texture:
			failed_tiles += 1
			continue
		var unit: float = pow(2.0, float(level)) * 0.5
		var tile := Sprite2D.new()
		tile.texture = texture
		tile.centered = false
		tile.region_enabled = true
		tile.region_rect = Rect2(GUTTER, GUTTER, CORE, CORE)
		tile.region_filter_clip_enabled = false # Use the neighboring-pixel gutters.
		tile.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		tile.position = Vector2(cell * CORE) * unit
		tile.scale = Vector2.ONE * unit
		add_child(tile)
		_tiles[key] = tile

func _visible_cells(level: int, minimum: Vector2, maximum: Vector2) -> Dictionary:
	var resolution: float = float(BASE_RESOLUTION) / pow(2.0, float(level))
	var scale_to_pixel: float = resolution / LOGICAL_SIZE
	var x0 := int(floor(minimum.x * scale_to_pixel / float(CORE)))
	var y0 := int(floor(minimum.y * scale_to_pixel / float(CORE)))
	var x1 := int(ceil(maximum.x * scale_to_pixel / float(CORE)))
	var y1 := int(ceil(maximum.y * scale_to_pixel / float(CORE)))
	var result: Dictionary = {}
	for y in range(y0, y1):
		for x in range(x0, x1):
			result["%d:%d:%d" % [level, x, y]] = Vector2i(x, y)
	return result

func _clear_tiles() -> void:
	for tile: Sprite2D in _tiles.values():
		tile.free()
	_tiles.clear()
	current_level = -1
