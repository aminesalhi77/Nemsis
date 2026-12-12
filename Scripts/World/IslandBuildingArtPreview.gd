extends RefCounted
## Read scene data without entering the scene tree. The resulting sprite-only
## visual has no Building script, economy, collision, registration or saves.
const Shadow = preload("res://Scripts/Managers/BuildingGroundShadow.gd")
const WORLD_SCALE: float = 1.4
const TRIAL_ART_SCALE: float = 46.0 / 64.0

static func describe(scene_path: String, requested_level: int) -> Dictionary:
	var packed: PackedScene = load(scene_path) as PackedScene
	if not packed:
		return {}
	var sample = packed.instantiate()
	if not sample is Building:
		if sample:
			sample.free()
		return {}
	var source: Sprite2D = sample.get_node_or_null("Sprite2D") as Sprite2D
	if not source or not source.texture:
		sample.free()
		return {}
	var level: int = clampi(requested_level, 1, sample.max_level)
	var footprint: Vector2i = sample.footprint_for_level(level)
	var texture: Texture2D = source.texture
	if level - 1 < sample.level_textures.size() and sample.level_textures[level - 1] != null:
		texture = sample.level_textures[level - 1]
	var sprite_scale: Vector2 = source.scale * WORLD_SCALE
	if sample.grows_with_level():
		var reference: float = 4.0 if sample.is_town_hall() else 2.0
		sprite_scale *= float(maxi(footprint.x, footprint.y)) / reference
	var result := {
		"name": sample.building_name,
		"max_level": sample.max_level,
		"level": level,
		"footprint": footprint,
		"texture": texture,
		"scale": sprite_scale * TRIAL_ART_SCALE
	}
	sample.free()
	return result

static func make_visual(spec: Dictionary, tile_size: Vector2) -> Node2D:
	if not spec.has("texture") or not spec.has("footprint"):
		return null
	var root := Node2D.new()
	var shadow = Shadow.new()
	shadow.name = "PreviewGroundShadow"
	shadow.z_index = -1
	root.add_child(shadow)
	shadow.configure(spec["footprint"], tile_size)
	var sprite := Sprite2D.new()
	sprite.name = "PreviewSprite"
	sprite.texture = spec["texture"]
	sprite.scale = spec["scale"]
	sprite.offset.y = -float(sprite.texture.get_height()) * 0.5
	root.add_child(sprite)
	return root
