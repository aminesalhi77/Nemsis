extends Node2D
class_name Building

signal upgraded(building: Building, new_level: int)
signal storage_changed(stored_gold: int, max_storage: int)
signal gold_collected(amount: int)

@export var building_name: String = "Basic Building"
@export var grid_size: Vector2i = Vector2i(1, 1) # E.g., 4x4 for Town Hall
@export var building_data: Dictionary = {}

@export_group("Economy & Storage")
@export var base_income_per_tick: int = -1 # Auto-resolved by building_name if < 0
@export var stored_gold: int = 0
@export var max_storage: int = 200

@export_group("Upgrade Settings")
@export var current_level: int = 1
@export var max_level: int = 3
@export var upgrade_cost: int = 500
@export var level_textures: Array[Texture2D] = []

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D

var grid_position: Vector2i = Vector2i.ZERO
var is_ghost: bool = false
var _storage_badge: Label = null

const DEFAULT_INCOMES: Dictionary = {
	"townhall": {"income": 35, "storage": 500},
	"goldmine": {"income": 25, "storage": 300},
	"marketplace": {"income": 20, "storage": 260},
	"manawell": {"income": 20, "storage": 250},
	"lavadragonlair": {"income": 18, "storage": 240},
	"coralreeftemple": {"income": 18, "storage": 240},
	"lushforest": {"income": 18, "storage": 240},
	"aviary": {"income": 18, "storage": 240},
	"dnasplicer": {"income": 12, "storage": 200},
	"militarybarracks": {"income": 8, "storage": 150},
	"blacksmith": {"income": 10, "storage": 160},
	"defensetower": {"income": 5, "storage": 120}
}

func _ready() -> void:
	_initialize_economy_defaults()
	_setup_storage_badge()
	_apply_level_visuals()
	GameManager.register_building(self)

func _exit_tree() -> void:
	GameManager.unregister_building(self)

func _initialize_economy_defaults() -> void:
	var key: String = building_name.to_lower().replace(" ", "")
	if not building_data.has("income"):
		if base_income_per_tick >= 0:
			building_data["income"] = base_income_per_tick
		elif DEFAULT_INCOMES.has(key):
			building_data["income"] = int(DEFAULT_INCOMES[key]["income"])
			if max_storage == 200:
				max_storage = int(DEFAULT_INCOMES[key]["storage"])
		else:
			building_data["income"] = 10

func _setup_storage_badge() -> void:
	_storage_badge = get_node_or_null("StorageBadge") as Label
	if not _storage_badge:
		_storage_badge = Label.new()
		_storage_badge.name = "StorageBadge"
		_storage_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_storage_badge.position = Vector2(-55, -130)
		_storage_badge.custom_minimum_size = Vector2(110, 24)
		_storage_badge.add_theme_color_override("font_color", Color("ffd86b"))
		_storage_badge.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
		_storage_badge.add_theme_constant_override("shadow_offset_x", 1)
		_storage_badge.add_theme_constant_override("shadow_offset_y", 2)
		_storage_badge.add_theme_font_size_override("font_size", 13)
		_storage_badge.z_index = 25
		add_child(_storage_badge)
	_update_storage_badge()

func _update_storage_badge() -> void:
	if not _storage_badge:
		return
	if is_ghost or stored_gold <= 0:
		_storage_badge.visible = false
	else:
		_storage_badge.visible = true
		var full_tag: String = " (FULL!)" if stored_gold >= max_storage else ""
		_storage_badge.text = "+%dG%s" % [stored_gold, full_tag]

func get_income_per_tick() -> int:
	return int(building_data.get("income", 0))

func accumulate_tick_income(style_multiplier: float = 1.0) -> void:
	if is_ghost:
		return
	var base_inc: int = get_income_per_tick()
	if base_inc <= 0 or stored_gold >= max_storage:
		return

	var generated: int = maxi(1, int(round(float(base_inc) * style_multiplier)))
	stored_gold = mini(max_storage, stored_gold + generated)
	_update_storage_badge()
	storage_changed.emit(stored_gold, max_storage)

func collect_stored_gold() -> int:
	if stored_gold <= 0:
		return 0

	var collected: int = stored_gold
	stored_gold = 0
	GameManager.add_gold(collected)
	_update_storage_badge()
	storage_changed.emit(stored_gold, max_storage)
	gold_collected.emit(collected)
	_play_collect_pop_effect(collected)
	return collected

func _play_collect_pop_effect(amount: int) -> void:
	# Quick visual scale pop + floating "+Gold" label
	if sprite:
		var base_scale: Vector2 = sprite.scale
		var tw: Tween = create_tween()
		tw.tween_property(sprite, "scale", base_scale * 1.12, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(sprite, "scale", base_scale, 0.14)

	var float_lbl := Label.new()
	float_lbl.text = "+%d Gold!" % amount
	float_lbl.position = Vector2(-45, -110)
	float_lbl.z_index = 150
	float_lbl.add_theme_color_override("font_color", Color("ffe066"))
	float_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	float_lbl.add_theme_font_size_override("font_size", 16)
	add_child(float_lbl)

	var f_tw: Tween = create_tween()
	f_tw.set_parallel(true)
	f_tw.tween_property(float_lbl, "position:y", float_lbl.position.y - 48.0, 0.75)
	f_tw.tween_property(float_lbl, "modulate:a", 0.0, 0.75)
	f_tw.chain().tween_callback(float_lbl.queue_free)

func is_dna_splicer() -> bool:
	return building_name.to_lower().replace(" ", "") == "dnasplicer"

func set_grid_position(grid_pos: Vector2i, world_pos: Vector2) -> void:
	grid_position = grid_pos
	position = world_pos

func set_ghost_mode(ghost_active: bool, is_valid: bool = true) -> void:
	is_ghost = ghost_active
	if is_ghost:
		modulate = Color(0.4, 1.0, 0.4, 0.65) if is_valid else Color(1.0, 0.3, 0.3, 0.65)
		z_index = 100
	else:
		modulate = Color.WHITE
		z_index = grid_position.x + grid_position.y + grid_size.x + grid_size.y
	_update_storage_badge()

func is_max_level() -> bool:
	return current_level >= max_level

func upgrade_building() -> bool:
	if current_level >= max_level:
		return false

	current_level += 1

	# Double income and increase storage cap per level
	var current_income: int = get_income_per_tick()
	if current_income > 0:
		building_data["income"] = current_income * 2
	max_storage = int(round(float(max_storage) * 1.75))
	upgrade_cost = int(round(float(upgrade_cost) * 1.6))

	_apply_level_visuals()
	_update_storage_badge()
	storage_changed.emit(stored_gold, max_storage)
	upgraded.emit(self, current_level)
	return true

func _apply_level_visuals() -> void:
	if not sprite:
		sprite = get_node_or_null("Sprite2D") as Sprite2D
	if not sprite:
		return

	var tex_index: int = current_level - 1
	if tex_index >= 0 and tex_index < level_textures.size() and level_textures[tex_index] != null:
		sprite.texture = level_textures[tex_index]

	# Always normalize Sprite2D offset so the bottom tip touches (0, 0) consistently
	_recalculate_sprite_offset()

func _recalculate_sprite_offset() -> void:
	if not sprite or not sprite.texture:
		return

	if sprite.centered:
		sprite.offset.y = -sprite.texture.get_height() * 0.5
	else:
		sprite.offset.y = -sprite.texture.get_height()
