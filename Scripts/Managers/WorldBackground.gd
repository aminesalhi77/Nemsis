extends CanvasLayer
class_name WorldBackground

const WORLD_SKY_BG_PATH: String = "res://Assets/Environment/World/BurnedCity_BG.png"

@export_group("World Sky Backdrop")
## Painted backdrop behind the whole world map: a burned city seen from the sky.
## It renders first (under the procedural haze/embers) and covers the viewport.
@export var use_sky_backdrop: bool = true
@export_range(0.0, 1.0) var sky_backdrop_dim: float = 0.35
@export var sky_backdrop_tint: Color = Color(0.72, 0.70, 0.78, 1.0)
@export var sky_backdrop_drift: Vector2 = Vector2(0.012, 0.006)

@export_group("Ocean & Abyss Palette")
@export var abyss_color: Color = Color("061428")
@export var deep_ocean_color: Color = Color("0d2747")
@export var mid_ocean_color: Color = Color("16406e")
@export var wave_highlight_color: Color = Color(0.32, 0.72, 0.95, 0.16)
@export var cloud_color: Color = Color(0.75, 0.90, 1.0, 0.10)
@export var mote_color: Color = Color(0.55, 0.92, 1.0, 0.55)

@export_group("Parallax Factors")
@export var wave_parallax: float = 0.22
@export var cloud_parallax: float = 0.45
@export var mote_parallax: float = 0.65

var target_camera: Camera2D = null
var _canvas: _OceanCanvas
var _sky_rect: TextureRect
var _sky_dim: ColorRect

func _ready() -> void:
	# Render behind WorldMap and all gameplay nodes, while scaling strictly in screen-space
	# so the ocean/abyss covers 100% of the viewport regardless of camera zoom!
	layer = -100

	# Painted sky backdrop lives on its own CanvasLayer at the very bottom, so the
	# procedural haze/ember canvas (layer -100) still draws on top of it.
	if use_sky_backdrop and ResourceLoader.exists(WORLD_SKY_BG_PATH):
		var sky_layer := CanvasLayer.new()
		sky_layer.name = "WorldSkyBackdrop"
		sky_layer.layer = -110
		add_child(sky_layer)

		var sky := TextureRect.new()
		sky.name = "BurnedCity"
		sky.texture = load(WORLD_SKY_BG_PATH) as Texture2D
		sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sky.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sky.modulate = Color(sky_backdrop_tint.r, sky_backdrop_tint.g, sky_backdrop_tint.b, 1.0)
		sky_layer.add_child(sky)
		_sky_rect = sky

		# Darken it so map tiles, buildings and the HUD stay readable on top.
		var dim := ColorRect.new()
		dim.name = "SkyDim"
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dim.color = Color(0.02, 0.02, 0.05, sky_backdrop_dim)
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sky_layer.add_child(dim)
		_sky_dim = dim

	_canvas = _OceanCanvas.new()
	_canvas.name = "ProceduralOceanCanvas"
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.bg_controller = self
	add_child(_canvas)

func _process(delta: float) -> void:
	if _sky_rect == null or not is_instance_valid(_sky_rect):
		return
	# Gentle drift linked to the map camera: reads as parallax, not a static image.
	var off: Vector2 = get_camera_offset()
	var t: float = Time.get_ticks_msec() / 1000.0
	_sky_rect.position = Vector2(
		-sin(t * 0.05) * 14.0 + off.x * sky_backdrop_drift.x,
		-cos(t * 0.04) * 9.0 + off.y * sky_backdrop_drift.y
	)
	# Slight over-scale so the drift never exposes an edge.
	_sky_rect.scale = Vector2(1.03, 1.03)

func set_camera(cam: Camera2D) -> void:
	target_camera = cam

## True when the painted burned-city backdrop replaced the procedural sky.
func has_sky_backdrop() -> bool:
	return use_sky_backdrop and _sky_rect != null and is_instance_valid(_sky_rect)

func get_camera_offset() -> Vector2:
	if target_camera and is_instance_valid(target_camera):
		return target_camera.global_position
	var vp: Viewport = get_viewport()
	if vp and vp.get_camera_2d():
		return vp.get_camera_2d().global_position
	return Vector2.ZERO


class _OceanCanvas extends Control:
	var bg_controller: WorldBackground
	var _time: float = 0.0
	var _clouds: Array[Dictionary] = []
	var _motes: Array[Dictionary] = []

	const CLOUD_TILE_W: float = 2200.0
	const CLOUD_TILE_H: float = 1400.0
	const MOTE_TILE_W: float = 1600.0
	const MOTE_TILE_H: float = 1000.0

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 402918

		for i in range(16):
			_clouds.append({
				"pos": Vector2(rng.randf_range(0.0, CLOUD_TILE_W), rng.randf_range(0.0, CLOUD_TILE_H)),
				"radius": rng.randf_range(75.0, 165.0),
				"speed": Vector2(rng.randf_range(12.0, 28.0), rng.randf_range(-4.0, 4.0)),
				"puff_offset": Vector2(rng.randf_range(40.0, 85.0), rng.randf_range(-18.0, 18.0)),
				"alpha_scale": rng.randf_range(0.65, 1.25)
			})

		for i in range(42):
			_motes.append({
				"pos": Vector2(rng.randf_range(0.0, MOTE_TILE_W), rng.randf_range(0.0, MOTE_TILE_H)),
				"size": rng.randf_range(1.8, 4.2),
				"phase": rng.randf_range(0.0, TAU),
				"drift": Vector2(rng.randf_range(-10.0, 10.0), rng.randf_range(-20.0, -6.0))
			})

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		if not bg_controller:
			return

		var vp_size: Vector2 = size
		if vp_size.x <= 1.0 or vp_size.y <= 1.0:
			vp_size = get_viewport_rect().size

		# 1. Base Magical Abyss & Deep Ocean Vertical Gradient
		# With the painted backdrop enabled the gradients act as haze, not a sky.
		var backdrop_alpha: float = 0.0 if bg_controller.has_sky_backdrop() else 1.0
		var top_col: Color = bg_controller.abyss_color
		var mid_col: Color = bg_controller.deep_ocean_color
		var bot_col: Color = bg_controller.mid_ocean_color
		if backdrop_alpha < 1.0:
			# Keep the haze soft and continuous: identical alpha at the seam so the
			# two gradient bands blend into one another over the backdrop.
			top_col.a = 0.26
			mid_col.a = 0.26
			bot_col.a = 0.38

		var pts_upper := PackedVector2Array([
			Vector2(0.0, 0.0),
			Vector2(vp_size.x, 0.0),
			Vector2(vp_size.x, vp_size.y * 0.55),
			Vector2(0.0, vp_size.y * 0.55)
		])
		var cols_upper := PackedColorArray([top_col, top_col, mid_col, mid_col])
		draw_polygon(pts_upper, cols_upper)

		var pts_lower := PackedVector2Array([
			Vector2(0.0, vp_size.y * 0.55),
			Vector2(vp_size.x, vp_size.y * 0.55),
			Vector2(vp_size.x, vp_size.y),
			Vector2(0.0, vp_size.y)
		])
		var cols_lower := PackedColorArray([mid_col, mid_col, bot_col, bot_col])
		draw_polygon(pts_lower, cols_lower)

		var cam_pos: Vector2 = bg_controller.get_camera_offset()

		# 2. Subtle Parallax Ocean Waves / Shimmering Currents
		var wave_spacing: float = 68.0
		var wave_scroll_y: float = fposmod(-cam_pos.y * bg_controller.wave_parallax + _time * 14.0, wave_spacing)
		var wave_scroll_x: float = -cam_pos.x * bg_controller.wave_parallax
		var row_count: int = int(ceil(vp_size.y / wave_spacing)) + 2

		for row in range(-1, row_count):
			var base_y: float = row * wave_spacing + wave_scroll_y
			var wave_pts := PackedVector2Array()
			var step_x: float = 36.0
			var x: float = -step_x
			while x <= vp_size.x + step_x * 2.0:
				var world_x: float = x - wave_scroll_x
				var wave_h: float = sin(world_x * 0.012 + _time * 1.35 + float(row) * 1.1) * 9.0
				wave_h += cos(world_x * 0.027 - _time * 0.85 + float(row) * 0.7) * 4.5
				wave_pts.append(Vector2(x, base_y + wave_h))
				x += step_x
			if wave_pts.size() >= 2:
				draw_polyline(wave_pts, bg_controller.wave_highlight_color, 2.2, true)

		# 3. Drifting Parallax Mist / Sky Clouds
		var cloud_shift: Vector2 = -cam_pos * bg_controller.cloud_parallax
		for cloud in _clouds:
			var base_p: Vector2 = cloud["pos"] + cloud["speed"] * _time + cloud_shift
			var cx: float = fposmod(base_p.x, CLOUD_TILE_W) - 220.0
			var cy: float = fposmod(base_p.y, CLOUD_TILE_H) - 180.0
			if cx > vp_size.x + 260.0 or cy > vp_size.y + 220.0:
				continue

			var r: float = cloud["radius"]
			var puff: Vector2 = cloud["puff_offset"]
			var col: Color = bg_controller.cloud_color
			col.a *= float(cloud["alpha_scale"])

			draw_circle(Vector2(cx, cy), r, col)
			draw_circle(Vector2(cx + puff.x, cy + puff.y), r * 0.78, col)
			draw_circle(Vector2(cx - puff.x * 0.85, cy + puff.y * 0.5), r * 0.68, col)

		# 4. Magical Bioluminescent / Arcane Motes Rising from the Abyss
		var mote_shift: Vector2 = -cam_pos * bg_controller.mote_parallax
		for mote in _motes:
			var mp: Vector2 = mote["pos"] + mote["drift"] * _time + mote_shift
			var mx: float = fposmod(mp.x, MOTE_TILE_W)
			var my: float = fposmod(mp.y, MOTE_TILE_H)
			if mx > vp_size.x + 20.0 or my > vp_size.y + 20.0:
				continue

			var pulse: float = 0.4 + 0.6 * (0.5 + 0.5 * sin(_time * 2.4 + float(mote["phase"])))
			var m_col: Color = bg_controller.mote_color
			m_col.a *= pulse
			draw_circle(Vector2(mx, my), float(mote["size"]), m_col)
