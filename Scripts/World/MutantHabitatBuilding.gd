extends Building
## Habitat scene prototype. Not yet offered for purchase: slot UI, real mutant
## rendering and safe assignment persistence must be connected before enabling.
const HabitatRules = preload("res://Scripts/World/MutantHabitatRules.gd")
const GeneLight = preload("res://Scripts/World/HabitatGeneLight.gd")

@export_enum("Pyro", "Terra", "Aqua", "Mecha", "Aether", "Umbra", "Prism") var habitat_gene: String = "Pyro"
var _gene_light: Variant = null
# Four stable corner slots, saved as owned instance UIDs rather than indices.
# Mutation/UI and handling of unknown/corrupt values are not yet integrated.
var habitat_slots: Variant = ["", "", "", ""]

func _ready() -> void:
	# Habitats are homes, not sources of gold or style.
	base_income_per_tick = 0
	max_storage = 0
	building_data["income"] = 0
	super._ready()
	_gene_light = GeneLight.new()
	_gene_light.name = "GeneLight"
	_gene_light.gene = habitat_gene
	add_child(_gene_light)
	_update_gene_light()

func _initialize_economy_defaults() -> void:
	building_data["income"] = 0
	max_storage = 0
	vault_capacity_bonus = 0
	style_bonus = 0

func grows_with_level() -> bool:
	return true

func footprint_for_level(level: int) -> Vector2i:
	var base: Vector2i = HabitatRules.footprint(level)
	if base == Vector2i.ZERO:
		return grid_size
	base *= _fine_footprint_factor
	return Vector2i(maxi(grid_size.x, base.x), maxi(grid_size.y, base.y))

func _apply_footprint_scale() -> void:
	if not sprite or not sprite.texture:
		return
	var image: Image = sprite.texture.get_image()
	if not image:
		return
	var bounds: Rect2i = image.get_used_rect()
	if bounds.size.x <= 0 or bounds.size.y <= 0:
		return
	var manager: Variant = _building_manager()
	var tile_width := 64.0
	var tile_height := 32.0
	if manager and manager.world_map:
		tile_width = manager.world_map.tile_width
		tile_height = manager.world_map.tile_height
	# The artwork's occupied region is fitted to the grid diamond, not the
	# transparent canvas. Visual alignment is provisional until engine review.
	var width: float = tile_width * float(grid_size.x)
	var height: float = tile_height * float(grid_size.y)
	sprite.scale = Vector2(width / float(bounds.size.x), height / float(bounds.size.y))

func _recalculate_sprite_offset() -> void:
	if not sprite or not sprite.texture:
		return
	var image: Image = sprite.texture.get_image()
	if not image:
		return
	var bounds: Rect2i = image.get_used_rect()
	var texture_center := Vector2(sprite.texture.get_size()) * 0.5
	var bounds_center_x: float = float(bounds.position.x) + float(bounds.size.x) * 0.5
	sprite.offset = Vector2(texture_center.x - bounds_center_x, texture_center.y - float(bounds.end.y))
	_update_gene_light()

func _update_gene_light() -> void:
	if not _gene_light or not sprite or not sprite.texture:
		return
	var img: Image = sprite.texture.get_image()
	if not img:
		return
	var bounds: Rect2i = img.get_used_rect()
	var height: float = float(bounds.size.y) * sprite.scale.y
	_gene_light.position = Vector2(0.0, -height * 0.67)
	_gene_light.glyph_size = clampf(height * 0.26, 8.0, 160.0)
	_gene_light.hover_height = clampf(height * 0.36, 12.0, 240.0)
	_gene_light.beam_width = clampf(height * 0.12, 4.0, 80.0)
	_gene_light.visible = not is_ghost
	_gene_light.queue_redraw()

func set_ghost_mode(ghost_active: bool, valid: bool = true) -> void:
	super.set_ghost_mode(ghost_active, valid)
	if _gene_light:
		_gene_light.visible = not ghost_active
