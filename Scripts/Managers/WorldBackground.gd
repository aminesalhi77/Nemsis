extends CanvasLayer
class_name WorldBackground

## Static burned-city backdrop painted behind the whole world map.
##
## This layer intentionally has **no** procedural drawing of any kind. An earlier
## revision drew an animated "ocean" (gradient bands, parallax waves, drifting
## clouds and arcane motes) on top of the painted art, which buried the map under
## a wall of moving blue lines. All of that has been removed: the only things this
## node renders now are the painted `BurnedCity_BG` texture and a flat dimming
## overlay that keeps map tiles, buildings and the HUD readable on top of it.

const WORLD_SKY_BG_PATH: String = "res://Assets/Environment/World/BurnedCity_BG.png"

@export_group("World Sky Backdrop")
## Painted backdrop behind the whole world map: a burned city seen from the sky.
@export var use_sky_backdrop: bool = true
## How hard the backdrop is darkened so the map stays readable on top of it.
@export_range(0.0, 1.0) var sky_backdrop_dim: float = 0.35
## Tint multiplied into the painted texture. Kept slightly cool/greyed so the warm
## embers in the art do not fight the HUD gold.
@export var sky_backdrop_tint: Color = Color(0.72, 0.70, 0.78, 1.0)

var target_camera: Camera2D = null
var _sky_rect: TextureRect
var _sky_dim: ColorRect

func _ready() -> void:
	# Render behind WorldMap and all gameplay nodes.
	layer = -100

	if not use_sky_backdrop or not ResourceLoader.exists(WORLD_SKY_BG_PATH):
		return

	# The painted backdrop lives on its own CanvasLayer at the very bottom so it
	# always sits under the map, buildings and HUD regardless of this node's layer.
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
	# Static: no drift, no over-scale, no per-frame work. The texture is authored
	# to be seen at its natural framing.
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

func set_camera(cam: Camera2D) -> void:
	# Kept so WorldMap.gd can hand over the map camera. The backdrop is static, so
	# the reference is only retained for callers that query it.
	target_camera = cam

## True when the painted burned-city backdrop is live.
func has_sky_backdrop() -> bool:
	return use_sky_backdrop and _sky_rect != null and is_instance_valid(_sky_rect)

func get_camera_offset() -> Vector2:
	if target_camera and is_instance_valid(target_camera):
		return target_camera.global_position
	var vp: Viewport = get_viewport()
	if vp and vp.get_camera_2d():
		return vp.get_camera_2d().global_position
	return Vector2.ZERO
