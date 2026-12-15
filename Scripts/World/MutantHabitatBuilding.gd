extends Building
## Habitat scene integration. Store, assignment, rendering and persistence are
## wired but remain untested in Godot; use disposable saves for initial review.
const HabitatRules = preload("res://Scripts/World/MutantHabitatRules.gd")
const GeneLight = preload("res://Scripts/World/HabitatGeneLight.gd")
const HabitatAssignments = preload("res://Scripts/World/MutantHabitatAssignments.gd")
const MutantVisualRegistry = preload("res://Scripts/Mutants/MutantVisuals.gd")
const MutantRigScript = preload("res://Scripts/Mutants/MutantRig.gd")

@export_enum("Pyro", "Terra", "Aqua", "Mecha", "Aether", "Umbra", "Prism") var habitat_gene: String = "Pyro"
var _gene_light: Variant = null
# Four stable corner slots, saved as owned instance UIDs rather than indices.
# Corrupt or unsupported saved metadata is preserved and kept read-only.
var habitat_slots: Variant = ["", "", "", ""]
var _saved_habitat_id: Variant = null
# New IDs are independent of gene, location and node name.
var _habitat_id: String = ""
var _saved_habitat_gene: Variant = null
var _metadata_read_only: bool = false
var _mutant_holder: Node2D = null
var _display_rigs: Array = []

func _ready() -> void:
	# This also runs for previews and restored nodes. A restored ID replaces the
	# temporary value in apply_saved_state; previews are excluded from saves.
	var bytes: PackedByteArray = Crypto.new().generate_random_bytes(16)
	if bytes.size() == 16:
		_habitat_id = "hab_" + bytes.hex_encode()
	else:
		_metadata_read_only = true
		push_error("Unable to create a habitat identity; assignments disabled.")
	# Habitats are homes, not sources of gold or style.
	base_income_per_tick = 0
	max_storage = 0
	building_data["income"] = 0
	super._ready()
	_gene_light = GeneLight.new()
	_gene_light.name = "GeneLight"
	_gene_light.gene = habitat_gene
	add_child(_gene_light)
	_mutant_holder = Node2D.new()
	_mutant_holder.name = "DisplayedMutants"
	_mutant_holder.y_sort_enabled = true
	add_child(_mutant_holder)
	if GameManager and not GameManager.mutants_inventory_changed.is_connected(_refresh_displayed_mutants):
		GameManager.mutants_inventory_changed.connect(_refresh_displayed_mutants)
	_update_gene_light()
	_refresh_displayed_mutants()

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
	_position_displayed_mutants()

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
	# Leave vertical room for a full-height mutant on the rear corner.
	_gene_light.hover_height = clampf(height * 0.85, 12.0, 240.0)
	_gene_light.beam_width = clampf(height * 0.12, 4.0, 80.0)
	_gene_light.visible = not is_ghost
	_gene_light.queue_redraw()

func set_ghost_mode(ghost_active: bool, valid: bool = true) -> void:
	super.set_ghost_mode(ghost_active, valid)
	if _gene_light:
		_gene_light.visible = not ghost_active
	if _mutant_holder:
		_mutant_holder.visible = not ghost_active

func _process(delta: float) -> void:
	super._process(delta)
	if not is_ghost and is_visible_in_tree():
		for rig in _display_rigs:
			if is_instance_valid(rig):
				rig.advance(delta)

## Metadata is serialized with the building, so movement and reload do not
## change its assignment identity. Old gene-based IDs remain valid.
func serialize_building() -> Dictionary:
	var state: Dictionary = super.serialize_building()
	state["habitat_id"] = _saved_habitat_id if _metadata_read_only else _habitat_id
	state["habitat_gene"] = _saved_habitat_gene if _metadata_read_only else habitat_gene
	state["habitat_slots"] = _copy_variant(habitat_slots)
	return state

func apply_saved_state(state: Dictionary) -> void:
	# Preserve raw values on invalid/missing metadata rather than manufacturing
	# an empty assignment, which could discard a player's existing references.
	_saved_habitat_id = _copy_variant(state.get("habitat_id"))
	_saved_habitat_gene = _copy_variant(state.get("habitat_gene"))
	habitat_slots = _copy_variant(state.get("habitat_slots"))
	_metadata_read_only = not state.has("habitat_id") or not state.has("habitat_gene") or not state.has("habitat_slots")
	_metadata_read_only = _metadata_read_only or not _valid_saved_habitat_id(_saved_habitat_id) or _saved_habitat_gene != habitat_gene
	if not _metadata_read_only:
		_habitat_id = _saved_habitat_id
	super.apply_saved_state(state)
	_refresh_displayed_mutants()

func _valid_saved_habitat_id(value: Variant) -> bool:
	if not value is String:
		return false
	# Existing saves used one ID per gene; retain it rather than remapping it.
	if value == building_name:
		return true
	if not value.begins_with("hab_") or value.length() != 36:
		return false
	for c in value.substr(4):
		if c not in "0123456789abcdef":
			return false
	return true

func has_usable_habitat_identity() -> bool:
	if _metadata_read_only or _habitat_id.is_empty() or not _valid_saved_habitat_id(_habitat_id):
		return false
	if not GameManager:
		return false
	# Reject a collision before purchase; assignment validation separately
	# rejects duplicates in a complete world snapshot.
	for other in GameManager.placed_buildings:
		if is_instance_valid(other) and other != self and not other.is_ghost and other.has_method("try_assign_mutant"):
			var other_state: Dictionary = other.serialize_building()
			if other_state.get("habitat_id") == _habitat_id:
				return false
	return true

func _copy_variant(value: Variant) -> Variant:
	return value.duplicate(true) if value is Array or value is Dictionary else value

## Validate a full live snapshot before changing anything; fail if saving or
## the world is unavailable. Filesystem atomicity remains untested.
func try_assign_mutant(uid: String) -> Dictionary:
	return _change_habitat_assignment(uid, -1)

func try_remove_mutant(corner: int) -> Dictionary:
	return _change_habitat_assignment("", corner)

func _change_habitat_assignment(uid: String, corner: int) -> Dictionary:
	if _metadata_read_only or is_ghost or not is_inside_tree() or not GameManager or not SaveManager:
		return {"ok": false, "reason": "habitat_unavailable"}
	var manager: Variant = _building_manager()
	if not manager or manager.is_placing or manager.is_moving or SaveManager._island_transition_in_progress:
		return {"ok": false, "reason": "world_unavailable"}
	GameManager.sync_placed_buildings_snapshot()
	var records: Array = GameManager.saved_buildings_snapshot.duplicate(true)
	var review: Array = records.duplicate(true)
	var result: Dictionary
	if corner < 0:
		result = HabitatAssignments.assign(records, review, GameManager.owned_mutants, _habitat_id, uid)
	else:
		result = HabitatAssignments.remove(records, review, GameManager.owned_mutants, _habitat_id, corner)
	if not result.get("ok", false):
		return result
	var new_slots: Variant = null
	for record in result["records"]:
		if record is Dictionary and record.get("habitat_id") == _habitat_id:
			new_slots = record.get("habitat_slots")
			break
	if not new_slots is Array:
		return {"ok": false, "reason": "habitat_not_found"}
	var old_slots: Variant = _copy_variant(habitat_slots)
	habitat_slots = new_slots.duplicate(true)
	if not SaveManager.save_game():
		habitat_slots = old_slots
		GameManager.sync_placed_buildings_snapshot()
		return {"ok": false, "reason": "save_failed"}
	_refresh_displayed_mutants()
	if corner < 0:
		# Only a successful saved assignment shows activity and arrival. Unknown
		# or unrigged mutants do not receive a fabricated character flourish.
		LibraryVFX.world_building(self, 7)
		var assigned_corner: int = int(result.get("corner", -1))
		for rig in _display_rigs:
			if is_instance_valid(rig) and int(rig.get_meta("habitat_corner", -2)) == assigned_corner:
				var height: float = float(rig.master_size.y) * absf(float(rig.scale.y))
				var center: Vector2 = to_local(rig.global_position) + Vector2(0.0, -height * 0.5)
				LibraryVFX.world_arrival(self, center, height * 1.5)
				break
	return {"ok": true, "corner": result.get("corner", corner), "primary_written": SaveManager._last_primary_write_ok}

func _refresh_displayed_mutants() -> void:
	if not _mutant_holder:
		return
	for child in _mutant_holder.get_children():
		_mutant_holder.remove_child(child)
		child.queue_free()
	_display_rigs.clear()
	if _metadata_read_only or not habitat_slots is Array or habitat_slots.size() != 4 or not GameManager:
		return
	for corner in range(4):
		if not habitat_slots[corner] is String or habitat_slots[corner].is_empty():
			continue
		var uid: String = habitat_slots[corner]
		var matches: Array = []
		for mutant in GameManager.owned_mutants:
			if mutant is Dictionary and str(mutant.get("uid", "")) == uid:
				matches.append(mutant)
		if matches.size() != 1:
			continue
		var data: Dictionary = matches[0]
		var genes: Variant = data.get("genes")
		if not genes is Array or habitat_gene not in genes:
			continue
		var identity := str(data.get("template_id", data.get("id", "")))
		var key: String = MutantVisualRegistry.resolve(identity, str(data.get("sheet_prefix", "")), str(data.get("name", "")))
		# Do not replace an unknown mutant with some other mutant's art.
		if key == "Unrigged":
			continue
		var visual: Dictionary = MutantVisualRegistry.definition(key)
		var rig: Variant = MutantRigScript.new()
		rig.auto_flex = key == "RiftBellower"
		_mutant_holder.add_child(rig)
		if not rig.build(str(visual.get("rig", "")), str(visual.get("motion", ""))):
			_mutant_holder.remove_child(rig)
			rig.queue_free()
			continue
		rig.set_meta("habitat_corner", corner)
		rig.play("idle", true, 0.0)
		_display_rigs.append(rig)
	_position_displayed_mutants()

func _position_displayed_mutants() -> void:
	if not sprite or not sprite.texture or _display_rigs.is_empty():
		return
	var image: Image = sprite.texture.get_image()
	if not image:
		return
	var bounds: Rect2i = image.get_used_rect()
	var width: float = float(bounds.size.x) * sprite.scale.x
	var height: float = float(bounds.size.y) * sprite.scale.y
	# Approximate corners inside the diamond; actual rig clipping, occlusion,
	# and placement must be checked in the game on every level and device.
	var corners: Array[Vector2] = [Vector2(0.0, -height * 0.82), Vector2(-width * 0.36, -height * 0.49), Vector2(width * 0.36, -height * 0.49), Vector2(0.0, -height * 0.16)]
	for rig in _display_rigs:
		if not is_instance_valid(rig):
			continue
		var corner: int = int(rig.get_meta("habitat_corner", 0))
		var master: Vector2 = rig.master_size
		var factor: float = minf(height * 0.55 / maxf(master.y, 1.0), width * 0.28 / maxf(master.x, 1.0))
		rig.scale = Vector2.ONE * maxf(0.001, factor)
		rig.position = corners[clampi(corner, 0, 3)]
