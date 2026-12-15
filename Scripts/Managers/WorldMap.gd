extends Node2D
class_name WorldMap

const GROUND_TEX_PATH: String = "res://Assets/Environment/GroundedMap_BG.png"
const IslandLayout = preload("res://Scripts/World/FloatingIslandLayout.gd")
const IslandAdapter = preload("res://Scripts/World/IslandWorldAdapter.gd")
const IslandBackdrop = preload("res://Scripts/World/FloatingSpaceBackdrop.gd")
const NativeStardustRequirement = preload("res://Scripts/World/NativeStardustRequirement.gd")
const MigrationPreflight = preload("res://Scripts/World/IslandMigrationPreflight.gd")
const MigrationDraft = preload("res://Scripts/World/IslandMigrationDraft.gd")
const FineGridDraft = preload("res://Scripts/World/IslandFineGridDraft.gd")
const FineGridExpansion = preload("res://Scripts/World/IslandFineGridExpansion.gd")
const FineGridReview = preload("res://Scripts/World/IslandFineGridReview.gd")
const FineGridTransaction = preload("res://Scripts/World/IslandFineGridTransaction.gd")
const ISLAND_ART: Texture2D = preload("res://Assets/Environment/FloatingIslands/Islands_Upscaled_Defringed.png")
const DETAILED_ISLAND_ART: Texture2D = preload("res://Assets/Environment/Source/FloatingIslands/Zoom_Composite_2x_Defringed_Draft.png")
const ISLAND_SPACE: Texture2D = preload("res://Assets/Environment/Source/FloatingIslands/Fantasy_Space_Selected.png")
const ISLAND_ART_SIZE := Vector2(1244.0, 864.0)
const ISLAND_SCALE: float = 64.0 / 36.0
const INVALID_GRID := Vector2i(1000000, 1000000)
# Calibrated against the 2x-upscaled artwork: the clear grass diamond is centred
# here; its conservative half-extents exclude the painted perimeter ruins.
const GROUND_SOURCE_SIZE := Vector2(2730.0, 1536.0)
const GROUND_FIELD_CENTER := Vector2(1364.0, 750.0)
const GROUND_FIELD_HALF := Vector2(1020.0, 610.0)
const PORTAL_TEXTURE: Texture2D = preload("res://Assets/Environment/Portal_Vortex.png")
const PORTAL_SHADER: Shader = preload("res://Scripts/Shaders/GroundedPortal.gdshader")
const RUNE_TEXTURE: Texture2D = preload("res://Assets/Environment/Ground_Rune.png")
const RUNE_SHADER: Shader = preload("res://Scripts/Shaders/GroundedRune.gdshader")

const PAUSE_MENU_SCENE_PATH: String = "res://Scenes/UI/PauseMenu.tscn"

@export_group("Grid Settings")
@export var map_radius: int = 20:
	set(value):
		map_radius = maxi(1, value)
		_update_ground()
		_update_camera_limits()
		_on_map_viewport_resized()
		queue_redraw()

@export var tile_width: float = 64.0:
	set(value):
		tile_width = maxf(8.0, value)
		_update_ground()
		_update_camera_limits()
		_on_map_viewport_resized()
		_rebuild_island_grid_cache()
		queue_redraw()

@export var tile_height: float = 64.0 * 380.0 / 552.0:
	set(value):
		tile_height = maxf(4.0, value)
		_update_ground()
		_update_camera_limits()
		_on_map_viewport_resized()
		_rebuild_island_grid_cache()
		queue_redraw()

@export_group("Environment Images")
@export var ground_texture: Texture2D
@export var show_subtle_grid_lines: bool = false
# Revert to the previous art without changing saved placement or layout.
@export var use_high_detail_islands: bool = true
# Experimental and disabled until disposable-save Godot tests pass.
@export var enable_experimental_fine_grid_conversion: bool = false

@export_group("Visuals & Colors")
@export var grass_color: Color = Color(0.18, 0.35, 0.16, 0.08)
@export var grass_alt_color: Color = Color(0.17, 0.33, 0.15, 0.08)
@export var grass_border_color: Color = Color(0.10, 0.23, 0.10, 0.055)
@export var hover_outline_color: Color = Color.WHITE
@export var hover_outline_width: float = 2.0
@export var hover_fill_color: Color = Color(1.0, 1.0, 1.0, 0.18)

@export_group("Camera Settings")
@export var zoom_speed: float = 0.1
@export var min_zoom: float = 0.2
@export var max_zoom: float = 3.6

# Legacy saves remain on the old map unless explicitly migrated.
var _island_placement_adapter: Variant = null
var _island_grids: Array = []
var _island_grid_line_segments := PackedVector2Array()
var _island_migration_dialog: ConfirmationDialog = null
var _island_migration_notice: AcceptDialog = null
var _island_migration_draft: Dictionary = {}
var _fine_grid_review: Dictionary = {}
var _fine_grid_dialog: ConfirmationDialog

var ground_image: Sprite2D
var pvp_scout_container: Node2D

var hovered_tile: Vector2i = Vector2i(-9999, -9999)
var has_hover: bool = false
var _footprint_origin: Vector2i = Vector2i.ZERO
var _footprint_size: Vector2i = Vector2i.ZERO
var _footprint_valid: bool = true
var _footprint_crowded: bool = false
var _show_footprint: bool = false

var camera: Camera2D
var is_dragging: bool = false
var _touch_points: Dictionary = {}      # finger index -> last screen position
var _touch_moved: float = 0.0
var _touch_pinch_distance: float = 0.0
var style_score: int = 0

func _ready() -> void:
	if GameManager.world_layout in ["floating_islands_v1", "floating_islands_v2"]:
		# Also guard direct scene launches, before restoring the island snapshot.
		if not NativeStardustRequirement.probe().get("ok", false):
			if SaveManager:
				SaveManager._island_transition_in_progress = true
			push_error(NativeStardustRequirement.MESSAGE)
			call_deferred("_native_stardust_unavailable")
			return
		_setup_floating_islands()
		if not _island_placement_adapter:
			SaveManager._island_transition_in_progress = true
			push_error("Island world could not be configured; saving paused to protect the snapshot")
			return
		if not get_node_or_null("IslandSpaceBackdrop/LibraryStardust"):
			# The backdrop already blocked saves and scheduled an error.
			return
	else:
		_setup_ground()
		_update_ground()
	_setup_camera()
	_connect_style_score_signals()
	call_deferred("_initialize_sanctuary_entities")
	queue_redraw()
	call_deferred("_consume_menu_handoff")

func _native_stardust_unavailable() -> void:
	OS.alert(NativeStardustRequirement.MESSAGE, "Native stardust required")
	get_tree().quit(1)

## The main menu can ask the hub to raise one of its overlay panels on arrival
## (ROSTER in the menu's nav strip). The request is a static on the menu script
## because the menu scene is freed before this one exists; it is cleared here so
## a later plain "go to base" does not reopen the panel.
func _consume_menu_handoff() -> void:
	var menu_script: Script = load("res://Scenes/UI/MainMenu.gd") as Script
	if menu_script == null:
		return
	var requested: String = str(menu_script.get("pending_panel"))
	if requested.is_empty():
		return
	menu_script.set("pending_panel", "")
	# One more frame so the UI manager has finished building its overlay host.
	await get_tree().process_frame
	var ui: Node = get_node_or_null("CanvasLayer")
	if ui == null:
		return
	if requested == "roster" and ui.has_method("open_roster_panel"):
		ui.call("open_roster_panel")
	elif requested == "shop" and ui.has_method("open_shop_panel"):
		ui.call("open_shop_panel")

func _setup_floating_islands() -> void:
	_island_grids = IslandLayout.grids()
	if GameManager.world_layout == "floating_islands_v2":
		_island_grids = FineGridExpansion.extend(FineGridDraft.refine_layout(_island_grids))
	_island_placement_adapter = IslandAdapter.new()
	if not _island_placement_adapter.configure(_island_grids):
		push_error("Floating island layout is invalid; do not restore a save into it")
		_island_placement_adapter = null
		return
	tile_width = 32.0 if GameManager.world_layout == "floating_islands_v2" else 64.0
	tile_height = 16.0 if GameManager.world_layout == "floating_islands_v2" else 32.0
	var old_ground := get_node_or_null("GroundedMap") as Sprite2D
	if old_ground:
		old_ground.hide()
	var art_origin: Vector2 = -ISLAND_ART_SIZE * 0.5 * ISLAND_SCALE
	var backdrop := IslandBackdrop.new()
	backdrop.name = "IslandSpaceBackdrop"
	var space_margin := Vector2(420.0, 300.0)
	backdrop.field_size = ISLAND_ART_SIZE + space_margin * 2.0
	backdrop.atmosphere_texture = ISLAND_SPACE
	backdrop.extra_space_life = true
	backdrop.require_native_stardust = true
	backdrop.position = art_origin - space_margin * ISLAND_SCALE
	backdrop.scale = Vector2.ONE * ISLAND_SCALE
	backdrop.z_index = -55
	backdrop.z_as_relative = false
	add_child(backdrop)
	ground_image = Sprite2D.new()
	ground_image.name = "FloatingIslandArt"
	ground_image.texture = DETAILED_ISLAND_ART if use_high_detail_islands else ISLAND_ART
	ground_image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	ground_image.centered = false
	ground_image.position = art_origin
	ground_image.scale = Vector2.ONE * (ISLAND_SCALE * 0.5)
	if use_high_detail_islands:
		# Review transform maps old 1244px art coordinates to 2048 concept
		# coordinates. Its inverse places the 4096px composite on the unchanged
		# old world/grid coordinates. Visual alignment is still provisional.
		var old_to_concept := Transform2D(Vector2(1.9357, 0.0009), Vector2(0.0009, 2.0436), Vector2(-180.5354, 124.3059))
		var old_to_world := Transform2D(Vector2(ISLAND_SCALE, 0), Vector2(0, ISLAND_SCALE), art_origin)
		var pixels_to_concept := Transform2D(Vector2(0.5, 0), Vector2(0, 0.5), Vector2.ZERO)
		ground_image.transform = old_to_world * old_to_concept.affine_inverse() * pixels_to_concept
	ground_image.z_index = -50
	ground_image.z_as_relative = false
	add_child(ground_image)
	var portal := Sprite2D.new()
	portal.name = "AnimatedIslandPortal"
	portal.texture = PORTAL_TEXTURE
	# Fit the vortex more closely to the painted arch; this affects only the
	# overlay, never the island, grid, camera or stored building coordinates.
	portal.position = (Vector2(949, 107) - ISLAND_ART_SIZE * 0.5) * ISLAND_SCALE
	portal.scale = Vector2(0.295, 0.325) * ISLAND_SCALE
	portal.z_index = -49
	portal.z_as_relative = false
	var mat := ShaderMaterial.new()
	mat.shader = PORTAL_SHADER
	portal.material = mat
	add_child(portal)

func _setup_ground() -> void:
	ground_image = get_node_or_null("GroundedMap") as Sprite2D
	if not ground_image:
		ground_image = Sprite2D.new()
		ground_image.name = "GroundedMap"
		add_child(ground_image)
	ground_image.z_index = -50
	ground_image.z_as_relative = false
	if ground_texture == null:
		ground_texture = load(GROUND_TEX_PATH) as Texture2D
	ground_image.texture = ground_texture
	_add_ground_portal()
	_add_ground_rune()


func _add_ground_portal() -> void:
	# Coordinates were measured on the artwork before its 2x upscale.
	# This child follows the background exactly as it scales and the camera pans.
	var portal := Sprite2D.new()
	portal.name = "AnimatedGroundPortal"
	portal.texture = PORTAL_TEXTURE
	portal.position = Vector2(1042.0, 105.5) * 2.0 - GROUND_SOURCE_SIZE * 0.5
	portal.z_index = 1
	var material := ShaderMaterial.new()
	material.shader = PORTAL_SHADER
	portal.material = material
	ground_image.add_child(portal)


func _add_ground_rune() -> void:
	# Relight the existing platform glyph only; no new obstacle or input region.
	var rune := Sprite2D.new()
	rune.name = "AnimatedGroundRune"
	rune.texture = RUNE_TEXTURE
	rune.position = Vector2(301.5, 147.5) * 2.0 - GROUND_SOURCE_SIZE * 0.5
	rune.z_index = 1
	var material := ShaderMaterial.new()
	material.shader = RUNE_SHADER
	rune.material = material
	ground_image.add_child(rune)

func _update_ground() -> void:
	if _island_placement_adapter:
		return
	if not is_inside_tree() or not ground_image or not ground_image.texture:
		return
	# A uniform scale preserves the authored composition. The field calibration
	# maps all grid vertices into the short grass, not the decorative perimeter.
	var bounds: Rect2 = get_map_world_bounds()
	ground_image.position = bounds.get_center()
	ground_image.scale = Vector2.ONE * (bounds.size.x / ground_image.texture.get_width())

func _connect_style_score_signals() -> void:
	if not GameManager.buildings_updated.is_connected(recalculate_style_score):
		GameManager.buildings_updated.connect(recalculate_style_score)
	var bm: BuildingManager = get_node_or_null("BuildingManager") as BuildingManager
	if bm and not bm.grid_entities_changed.is_connected(recalculate_style_score):
		bm.grid_entities_changed.connect(recalculate_style_score)

func _initialize_sanctuary_entities() -> void:
	var bm: BuildingManager = get_node_or_null("BuildingManager") as BuildingManager
	if GameManager.world_layout in ["floating_islands_v1", "floating_islands_v2"]:
		var verification: Dictionary = MigrationPreflight.inspect_island_save(GameManager.saved_buildings_snapshot, _island_grids, GameManager.world_layout)
		if not verification.get("ok", false):
			# Prevent autosave or later purchases from overwriting the preserved
			# snapshot when even one building cannot be safely restored.
			SaveManager._island_transition_in_progress = true
			_show_migration_message("This island save could not be safely restored. Saving is paused to protect your data. A pre-island backup may be available in your user save folder.")
			return
	if SaveManager._fine_grid_reload_pending and (GameManager.world_layout != "floating_islands_v2" or not bm):
		SaveManager._island_transition_in_progress = true
		_show_migration_message("The finer-grid scene could not be restored. Saving remains paused; keep your pre-fine-grid backup.")
		return
	if GameManager.has_restored_world_once:
		if bm:
			# Preserve old obstacle data in saves, but do not restore blocking props.
			bm.restore_saved_world(GameManager.saved_buildings_snapshot, [])
	else:
		# New maps start clear; old obstacles remain archived, never spawned.
		GameManager.sync_placed_buildings_snapshot()
	if SaveManager._fine_grid_reload_pending:
		if not _fine_grid_restore_matches(bm, GameManager.saved_buildings_snapshot):
			SaveManager._island_transition_in_progress = true
			_show_migration_message("The finer-grid base did not fully restore. Saving remains paused; keep your pre-fine-grid backup.")
			return
		# Refresh display signals without re-evaluating quests or granting rewards
		# during a save conversion. Keep saves paused throughout these signals.
		GameManager.recalculate_vault_capacity()
		GameManager.notify_builder_state_changed()
		GameManager.town_hall_level_changed.emit(GameManager.get_town_hall_level())
		GameManager.quest_updated.emit(GameManager.current_quest)
		GameManager.buildings_updated.emit()
		SaveManager._fine_grid_reload_pending = false
		SaveManager._island_transition_in_progress = false
	recalculate_style_score()
	if GameManager.world_layout == "grounded":
		call_deferred("_offer_floating_island_migration")
	elif GameManager.world_layout == "floating_islands_v1" and enable_experimental_fine_grid_conversion:
		call_deferred("_offer_fine_grid_conversion")

# Experimental opt-in only. No conversion occurs without the player's
# confirmation, a fresh review, a verified backup and a guarded transaction.
func _offer_fine_grid_conversion() -> void:
	if not enable_experimental_fine_grid_conversion or GameManager.fine_grid_offer_shown or GameManager.world_layout != "floating_islands_v1" or SaveManager._island_transition_in_progress:
		return
	var bm: BuildingManager = get_node_or_null("BuildingManager") as BuildingManager
	if not bm or bm.is_placing or bm.is_moving or not bm.buildings_container:
		return
	GameManager.sync_placed_buildings_snapshot()
	var records: Array = GameManager.saved_buildings_snapshot.duplicate(true)
	_fine_grid_review = FineGridReview.create(records, IslandLayout.grids())
	if not _fine_grid_review.get("ok", false):
		_show_migration_message("The finer grid cannot be offered safely (stage: %s). Your current layout is unchanged." % str(_fine_grid_review.get("reason", "unknown")))
		GameManager.fine_grid_offer_shown = true
		return
	GameManager.fine_grid_offer_shown = true
	_fine_grid_dialog = ConfirmationDialog.new()
	_fine_grid_dialog.title = "Experimental finer island grid"
	_fine_grid_dialog.dialog_text = "This converts %d buildings to smaller tiles. Existing positions and reserved areas are mapped to the new grid; building visuals become smaller.\n\nThis is experimental and has not been tested on real saves. Back up your entire save folder first. A separate backup will also be attempted. Cancel keeps your current grid." % records.size()
	_fine_grid_dialog.ok_button_text = "Convert after backup"
	_fine_grid_dialog.cancel_button_text = "Keep current grid"
	_fine_grid_dialog.confirmed.connect(_confirm_fine_grid_conversion)
	add_child(_fine_grid_dialog)
	_fine_grid_dialog.popup_centered()

func _confirm_fine_grid_conversion() -> void:
	var bm: BuildingManager = get_node_or_null("BuildingManager") as BuildingManager
	var main: Node = get_parent()
	if not enable_experimental_fine_grid_conversion or GameManager.world_layout != "floating_islands_v1" or SaveManager._island_transition_in_progress or not bm or not bm.buildings_container or bm.is_placing or bm.is_moving or not main or not main.has_method("go_to_base") or bool(main.get("_is_transitioning")):
		_show_migration_message("Finish the current action and revisit your base to try again. No conversion was performed.")
		return
	GameManager.sync_placed_buildings_snapshot()
	var records: Array = GameManager.saved_buildings_snapshot.duplicate(true)
	var approved: Dictionary = FineGridReview.confirm_copy(_fine_grid_review, records, IslandLayout.grids(), true)
	if not approved.get("ok", false):
		_show_migration_message("The base changed or the conversion failed validation (stage: %s). No conversion was performed." % str(approved.get("reason", "unknown")))
		return
	var backup_path: String = SaveManager.create_island_migration_backup("floating_islands_v1")
	if backup_path.is_empty():
		_show_migration_message("The separate backup could not be verified (stage: %s). No conversion was performed." % SaveManager.island_backup_failure_stage)
		return
	if GameManager.world_layout != "floating_islands_v1" or GameManager.saved_buildings_snapshot != records:
		_show_migration_message("Your base changed while preparing the backup. No conversion was performed.")
		return
	# From here, a failure leaves saving paused. A verified independent backup is
	# kept; never silently overwrite or attempt recovery on an unknown failure.
	SaveManager._island_transition_in_progress = true
	var converted: Array = approved["records"]
	var result: Dictionary = FineGridTransaction.commit(SaveManager, GameManager.world_layout, GameManager.saved_buildings_snapshot, records, converted, backup_path)
	if not result.get("ok", false):
		_show_migration_message("Conversion stopped (stage: %s). Saving is paused. Keep the backup %s and restore it before continuing." % [str(result.get("stage", "unknown")), backup_path.get_file()])
		return
	SaveManager._fine_grid_reload_pending = true
	for child in bm.buildings_container.get_children():
		if child is Building:
			child.free()
	bm.placed_buildings.clear()
	GameManager.saved_buildings_snapshot = converted.duplicate(true)
	GameManager.has_restored_world_once = true
	GameManager.world_layout = "floating_islands_v2"
	# Main.go_to_base's normal save is blocked until the new scene is restored.
	main.call("go_to_base")

func _fine_grid_restore_matches(bm: BuildingManager, records: Array) -> bool:
	if not bm or not bm.buildings_container:
		return false
	var restored: Array[Building] = []
	for child in bm.buildings_container.get_children():
		if child is Building:
			restored.append(child)
	if restored.size() != records.size():
		return false
	for index in range(records.size()):
		var record: Variant = records[index]
		var building: Building = restored[index]
		if not record is Dictionary or building.is_ghost:
			return false
		if building.grid_position != Vector2i(int(record.get("grid_x", 0)), int(record.get("grid_y", 0))):
			return false
		if building.grid_size != Vector2i(int(record.get("size_x", 0)), int(record.get("size_y", 0))):
			return false
		if building.current_level != int(record.get("current_level", 1)) or building._fine_footprint_factor != int(record.get("fine_footprint_factor", 1)):
			return false
		if building.building_name != str(record.get("building_name", "")):
			return false
	return true

func _offer_floating_island_migration() -> void:
	if GameManager.world_layout != "grounded" or not SaveManager:
		return
	var bm: BuildingManager = get_node_or_null("BuildingManager") as BuildingManager
	if not bm or bm.is_placing or bm.is_moving:
		return
	# Check original snapshots before syncing restored objects: a missing scene or
	# invalid old record must not be silently removed during migration.
	var original_check: Dictionary = MigrationPreflight.inspect(GameManager.saved_buildings_snapshot, IslandLayout.grids())
	if not original_check.get("complete", false):
		var unsafe_record: bool = false
		for issue: Dictionary in original_check.get("issues", []):
			if issue.get("reason", "") != "no_space_found":
				unsafe_record = true
		if unsafe_record:
			SaveManager._island_transition_in_progress = true
			_show_migration_message("Some saved building data could not be safely restored. Saving is paused to protect your data.")
		else:
			_show_migration_message("The island layout could not fit your base. Your current base remains unchanged.")
		return
	GameManager.sync_placed_buildings_snapshot()
	var records: Array = GameManager.saved_buildings_snapshot.duplicate(true)
	var islands: Array = IslandLayout.grids()
	var check: Dictionary = MigrationPreflight.inspect(records, islands)
	if not check.get("complete", false):
		_show_migration_message("This base cannot be moved safely yet. Your current base remains unchanged.")
		return
	_island_migration_draft = MigrationDraft.create(records, islands)
	var lines: Array[String] = []
	for item: Dictionary in _island_migration_draft["proposal"]["proposals"]:
		var record: Dictionary = records[item["record_index"]]
		var label: String = str(record.get("building_name", "Building"))
		var dest: Vector2i = item["cell"]
		lines.append("%s → %s, tile (%d, %d)" % [label, str(item["island_id"]).replace("_", " "), dest.x, dest.y])
	var details: String = "\n".join(PackedStringArray(lines)) if not lines.is_empty() else "Your base is currently empty."
	_island_migration_dialog = ConfirmationDialog.new()
	_island_migration_dialog.title = "Move to the floating islands?"
	_island_migration_dialog.dialog_text = "Your buildings will be rearranged onto separate islands. An extra backup is saved first. You can cancel and keep the current map.\n\n" + details
	_island_migration_dialog.ok_button_text = "Move base"
	_island_migration_dialog.cancel_button_text = "Keep current map"
	_island_migration_dialog.confirmed.connect(_confirm_floating_island_migration)
	add_child(_island_migration_dialog)
	_island_migration_dialog.popup_centered()

func _confirm_floating_island_migration() -> void:
	# Do not migrate or save a layout that cannot be entered on this build.
	if not NativeStardustRequirement.probe().get("ok", false):
		_show_migration_message(NativeStardustRequirement.MESSAGE)
		return
	var bm: BuildingManager = get_node_or_null("BuildingManager") as BuildingManager
	var main: Node = get_parent()
	if not bm or bm.is_placing or bm.is_moving or not main or not main.has_method("go_to_base"):
		_show_migration_message("Finish the current action and revisit your base to try again.")
		return
	if bool(main.get("_is_transitioning")):
		_show_migration_message("Please wait for the current scene transition and try again.")
		return
	GameManager.sync_placed_buildings_snapshot()
	var records: Array = GameManager.saved_buildings_snapshot.duplicate(true)
	var islands: Array = IslandLayout.grids()
	var checked: Dictionary = MigrationPreflight.inspect(records, islands)
	var reviewed: Dictionary = MigrationDraft.rebase_volatile(records, islands, _island_migration_draft)
	var prepared: Dictionary = MigrationDraft.prepare_copy(records, islands, reviewed, true)
	if not checked.get("complete", false) or not prepared.get("ok", false):
		_show_migration_message("Your base changed or could not be safely mapped. Your current base is unchanged; revisit it to try again.")
		return
	var adapter = IslandAdapter.new()
	if not adapter.configure(islands):
		_show_migration_message("The island layout is invalid. Your current base is unchanged.")
		return
	var converted: Array = prepared["records"]
	for record: Dictionary in converted:
		var local := Vector2i(int(record["grid_x"]), int(record["grid_y"]))
		var global_hit: Dictionary = adapter.local_to_global(str(record["island_id"]), local)
		if global_hit.is_empty():
			_show_migration_message("An island location is invalid. Your current base is unchanged.")
			return
		var global: Vector2i = global_hit["cell"]
		record["grid_x"] = global.x
		record["grid_y"] = global.y
	if not MigrationPreflight.inspect_island_save(converted, islands).get("ok", false):
		_show_migration_message("The proposed island layout could not be validated. Your current base is unchanged.")
		return
	var backup_path: String = SaveManager.create_island_migration_backup()
	if backup_path.is_empty():
		_show_migration_message("A verified backup could not be created (stage: %s). Your current base is unchanged." % SaveManager.island_backup_failure_stage)
		return
	if GameManager.saved_buildings_snapshot != records:
		_show_migration_message("Your base changed while preparing the backup. Your current base is unchanged; revisit it to try again.")
		return
	# No yields: block saves while removing old nodes and swapping snapshots.
	SaveManager._island_transition_in_progress = true
	for child in bm.buildings_container.get_children():
		if child is Building:
			child.free()
	bm.placed_buildings.clear()
	GameManager.saved_buildings_snapshot = converted
	GameManager.has_restored_world_once = true
	GameManager.world_layout = "floating_islands_v1"
	SaveManager._island_transition_in_progress = false
	if not SaveManager.save_game():
		# No new copy was committed. Rebuild the old live base; the separate
		# verified pre-migration backup also remains.
		SaveManager._island_transition_in_progress = true
		GameManager.world_layout = "grounded"
		GameManager.saved_buildings_snapshot = records
		bm.restore_saved_world(records, [])
		SaveManager._island_transition_in_progress = false
		_show_migration_message("Saving the new layout failed. Your old base was restored and a backup was kept.")
		return
	# A backup-only success is still committed and is selected on reload.
	# Do not roll back in memory after a durable copy has been written.
	if not SaveManager._last_primary_write_ok:
		push_warning("Island migration committed to backup only; primary save needs attention")
	# Main.go_to_base writes once more, then replaces the old scene.
	main.call("go_to_base")

func _show_migration_message(message: String) -> void:
	_island_migration_notice = AcceptDialog.new()
	_island_migration_notice.title = "Floating island migration"
	_island_migration_notice.dialog_text = message
	add_child(_island_migration_notice)
	_island_migration_notice.popup_centered()

# BuildingManager retains old obstacle records while this map suppresses them.
func archives_legacy_obstacles() -> bool:
	return true

func recalculate_style_score() -> int:
	var unique_types: Dictionary = {}
	var deco_and_level_bonus: int = 0

	for b in GameManager.placed_buildings:
		if is_instance_valid(b) and not b.is_ghost:
			var type_key: String = b.building_name.to_lower().replace(" ", "")
			if type_key == "citypath":
				continue # Cosmetic paths must not boost gold production.
			if b.is_decoration:
				deco_and_level_bonus += maxi(15, b.style_bonus)
			else:
				unique_types[type_key] = true
			if b.current_level > 1:
				deco_and_level_bonus += (b.current_level - 1) * 3

	style_score = (unique_types.size() * 10) + deco_and_level_bonus
	GameManager.set_style_score(style_score)
	return style_score

# --- PHASE 4: CENTRALIZED MODAL INPUT GUARD (Prevents clicks/scrolls leaking to map underneath UI) ---

func is_ui_modal_open() -> bool:
	if _fine_grid_dialog and is_instance_valid(_fine_grid_dialog) and _fine_grid_dialog.visible:
		return true
	if _island_migration_dialog and is_instance_valid(_island_migration_dialog) and _island_migration_dialog.visible:
		return true
	if _island_migration_notice and is_instance_valid(_island_migration_notice) and _island_migration_notice.visible:
		return true
	if get_node_or_null("PauseMenu"):
		return true

	# Check ShopUI (full-screen takeover, so its own is_open() is authoritative)
	var shop_ui: Node = get_node_or_null("ShopUI")
	if shop_ui and shop_ui.has_method("is_open") and bool(shop_ui.call("is_open")):
		return true

	# Check WorldMap sibling CanvasLayer modals (RosterUI, DNASplicerUI, AchievementsUI, DailyLoginUI, LeaderboardUI)
	for modal_name in ["RosterUI", "DNASplicerUI", "AchievementsUI", "DailyLoginUI", "LeaderboardUI", "SettingsMenu"]:
		var layer_node: Node = get_node_or_null(modal_name)
		if layer_node:
			if layer_node is CanvasItem and (layer_node as CanvasItem).visible:
				return true
			if layer_node is CanvasLayer:
				if not (layer_node as CanvasLayer).visible:
					continue
				for ch in layer_node.get_children():
					if ch is Control and (ch as Control).visible:
						return true

	# Check HUD CanvasLayer popups (SettingsMenu, MailboxPopup, AttackModeModal, ConfirmationDialog)
	var hud: Node = get_node_or_null("CanvasLayer")
	if hud:
		for path in ["HudRoot/AttackModeModal", "HudRoot/FireTransition", "BreedDnaInventory"]:
			var overlay := hud.get_node_or_null(path) as Control
			if overlay and overlay.visible:
				return true
		for popup_name in ["MailboxPopup", "AttackModeModal", "SettingsMenu", "ConfirmationDialog"]:
			var pop: Node = hud.get_node_or_null(popup_name)
			if pop:
				if pop is Control and (pop as Control).visible:
					return true
				elif pop is CanvasLayer and (pop as CanvasLayer).visible:
					return true

	return false

# --- CO-ORDINATED CLASH-OF-CLANS FOOTPRINT OVERLAY ---

func set_placement_footprint_preview(origin: Vector2i, size: Vector2i, valid: bool, crowded: bool = false) -> void:
	_footprint_origin = origin
	_footprint_size = size
	_footprint_valid = valid
	_footprint_crowded = valid and crowded
	_show_footprint = true
	queue_redraw()

func clear_placement_footprint_preview() -> void:
	if _show_footprint:
		_show_footprint = false
		queue_redraw()

func _setup_camera() -> void:
	camera = get_node_or_null("Camera2D") as Camera2D
	if not camera:
		camera = Camera2D.new()
		camera.name = "Camera2D"
		add_child(camera)

	camera.enabled = true
	camera.position = Vector2.ZERO
	camera.make_current()
	_update_camera_limits()
	var initial_zoom: float = _effective_min_zoom()
	camera.zoom = Vector2(initial_zoom, initial_zoom)
	if not get_viewport().size_changed.is_connected(_on_map_viewport_resized):
		get_viewport().size_changed.connect(_on_map_viewport_resized)
	_clamp_camera_position()

func get_map_world_bounds() -> Rect2:
	if _island_placement_adapter:
		return Rect2(-ISLAND_ART_SIZE * 0.5 * ISLAND_SCALE, ISLAND_ART_SIZE * ISLAND_SCALE)
	var grid_half: Vector2 = Vector2(tile_width, tile_height) * (float(map_radius) + 0.5)
	var art_scale: float = maxf(grid_half.x / GROUND_FIELD_HALF.x, grid_half.y / GROUND_FIELD_HALF.y)
	var art_size: Vector2 = GROUND_SOURCE_SIZE * art_scale
	var art_origin: Vector2 = -GROUND_FIELD_CENTER * art_scale
	return Rect2(art_origin, art_size)


func _effective_min_zoom() -> float:
	# Never zoom out far enough to show an empty strip outside the terrain.
	var view: Vector2 = get_viewport().get_visible_rect().size
	var bounds: Rect2 = get_map_world_bounds()
	return minf(max_zoom, maxf(min_zoom, maxf(view.x / bounds.size.x, view.y / bounds.size.y)))


func _on_map_viewport_resized() -> void:
	if not camera:
		return
	var z: float = clampf(camera.zoom.x, _effective_min_zoom(), max_zoom)
	camera.zoom = Vector2(z, z)
	_clamp_camera_position()

func _update_camera_limits() -> void:
	if not camera:
		return
	var bounds: Rect2 = get_map_world_bounds()
	camera.limit_left = int(floor(bounds.position.x))
	camera.limit_right = int(ceil(bounds.end.x))
	camera.limit_top = int(floor(bounds.position.y))
	camera.limit_bottom = int(ceil(bounds.end.y))

func _clamp_camera_position() -> void:
	if not camera:
		return

	var bounds: Rect2 = get_map_world_bounds()
	var vp: Viewport = get_viewport()
	var half_view: Vector2 = Vector2.ZERO
	if vp:
		half_view = (vp.get_visible_rect().size * 0.5) / camera.zoom

	var min_x: float = bounds.position.x + half_view.x
	var max_x: float = bounds.end.x - half_view.x
	var min_y: float = bounds.position.y + half_view.y
	var max_y: float = bounds.end.y - half_view.y

	if min_x > max_x:
		camera.position.x = bounds.get_center().x
	else:
		camera.position.x = clampf(camera.position.x, min_x, max_x)

	if min_y > max_y:
		camera.position.y = bounds.get_center().y
	else:
		camera.position.y = clampf(camera.position.y, min_y, max_y)

# --- CAMERA & PAUSE CONTROLS ---
func _open_pause_menu() -> void:
	if get_node_or_null("PauseMenu") or not ResourceLoader.exists(PAUSE_MENU_SCENE_PATH):
		return
	var scene: PackedScene = load(PAUSE_MENU_SCENE_PATH) as PackedScene
	if scene:
		var pause_menu: CanvasLayer = scene.instantiate() as CanvasLayer
		pause_menu.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
		add_child(pause_menu)
		get_tree().paused = true

func _notify_hud_panning(panning: bool) -> void:
	var hud: Node = get_node_or_null("CanvasLayer")
	if hud and hud.has_method("set_map_panning_active"):
		hud.set_map_panning_active(panning)

func _unhandled_input(event: InputEvent) -> void:
	# The camera is built in _setup_camera(); if a stray event arrives before that
	# (or the node was freed) every branch below would dereference null.
	if camera == null or not is_instance_valid(camera):
		return
	if is_ui_modal_open():
		if is_dragging:
			is_dragging = false
			_notify_hud_panning(false)
		return

	if event.is_action_pressed("ui_cancel"):
		_open_pause_menu()
		get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.zoom += Vector2(zoom_speed, zoom_speed)
			camera.zoom = camera.zoom.clamp(Vector2(_effective_min_zoom(), _effective_min_zoom()), Vector2(max_zoom, max_zoom))
			_clamp_camera_position()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.zoom -= Vector2(zoom_speed, zoom_speed)
			camera.zoom = camera.zoom.clamp(Vector2(_effective_min_zoom(), _effective_min_zoom()), Vector2(max_zoom, max_zoom))
			_clamp_camera_position()
		elif event.button_index == MOUSE_BUTTON_RIGHT or event.button_index == MOUSE_BUTTON_MIDDLE:
			is_dragging = event.pressed
			_notify_hud_panning(is_dragging)

	elif event is InputEventMouseMotion and is_dragging:
		camera.position -= event.relative / camera.zoom
		_clamp_camera_position()
	elif event is InputEventMagnifyGesture:
		# Trackpads on desktop and pinch-zoom on Android both arrive as magnify.
		var target_zoom: float = camera.zoom.x * event.factor
		target_zoom = clampf(target_zoom, _effective_min_zoom(), max_zoom)
		camera.zoom = Vector2(target_zoom, target_zoom)
		_clamp_camera_position()
	elif event is InputEventScreenTouch:
		if event.pressed:
			_touch_points[event.index] = event.position
			_touch_moved = 0.0
		else:
			_touch_points.erase(event.index)
		if _touch_points.is_empty():
			_touch_moved = 0.0
			if is_dragging:
				is_dragging = false
				_notify_hud_panning(false)
		_touch_pinch_distance = _current_pinch_distance()
	elif event is InputEventScreenDrag:
		_touch_points[event.index] = event.position
		if _touch_points.size() >= 2:
			if is_dragging:
				is_dragging = false
				_notify_hud_panning(false)
			var dist: float = _current_pinch_distance()
			if _touch_pinch_distance > 1.0 and dist > 1.0:
				var z: float = clampf(camera.zoom.x * (dist / _touch_pinch_distance), _effective_min_zoom(), max_zoom)
				camera.zoom = Vector2(z, z)
				_clamp_camera_position()
			_touch_pinch_distance = dist
			_touch_moved += event.relative.length()
		else:
			# One-finger drag pans the map (right-drag equivalent on desktop).
			if not is_dragging:
				is_dragging = true
				_notify_hud_panning(true)
			camera.position -= event.relative / camera.zoom
			_clamp_camera_position()
			_touch_moved += event.relative.length()

## Pinch distance between the two tracked touch points (0.0 when fewer than two).
func _current_pinch_distance() -> float:
	var pts: Array = []
	for key in _touch_points.keys():
		var p: Vector2 = _touch_points[key]
		if p != Vector2.INF:
			pts.append(p)
	if pts.size() < 2:
		return 0.0
	return (pts[0] as Vector2).distance_to(pts[1] as Vector2)



# --- MAP LOGIC ---
func _input(event: InputEvent) -> void:
	if is_ui_modal_open():
		if has_hover:
			has_hover = false
			queue_redraw()
		return

	# Touch screens never emit InputEventMouseMotion on Android, so follow a
	# dragging finger for the hover highlight too (desktop keeps the pointer path).
	var hover_screen: Vector2 = Vector2.INF
	if event is InputEventMouseMotion or event is InputEventScreenTouch:
		hover_screen = event.position
	elif event is InputEventScreenDrag:
		hover_screen = event.position

	if hover_screen == Vector2.INF:
		return

	if true:
		var mouse_local: Vector2 = get_canvas_transform().affine_inverse() * hover_screen
		var grid_pos: Vector2i = world_to_map(mouse_local)
		var is_inside_grass: bool = (abs(grid_pos.x) <= map_radius and abs(grid_pos.y) <= map_radius)

		if is_inside_grass:
			if not has_hover or hovered_tile != grid_pos:
				hovered_tile = grid_pos
				has_hover = true
				queue_redraw()
		else:
			if has_hover:
				has_hover = false
				queue_redraw()

## Shared placement boundary for new placements, moves and expansion. The
## grounded map retains its original rectangular grid when no adapter exists.
func is_footprint_on_map(origin: Vector2i, size: Vector2i) -> bool:
	if size.x <= 0 or size.y <= 0:
		return false
	if _island_placement_adapter:
		return _island_placement_adapter.footprint_fits(origin, size)
	var last := origin + size - Vector2i.ONE
	return origin.x >= -map_radius and origin.y >= -map_radius and last.x <= map_radius and last.y <= map_radius

func map_to_world(grid: Vector2i) -> Vector2:
	if _island_placement_adapter:
		var hit: Dictionary = _island_placement_adapter.global_to_art_center(grid)
		return (hit["point"] - ISLAND_ART_SIZE * 0.5) * ISLAND_SCALE if not hit.is_empty() else Vector2.ZERO
	return Vector2((grid.x - grid.y) * (tile_width * 0.5), (grid.x + grid.y) * (tile_height * 0.5))

func footprint_anchor(origin: Vector2i, size: Vector2i) -> Vector2:
	if _island_placement_adapter:
		var hit: Dictionary = _island_placement_adapter.footprint_art_corner(origin, size)
		return (hit["point"] - ISLAND_ART_SIZE * 0.5) * ISLAND_SCALE if not hit.is_empty() else Vector2.ZERO
	var bottom_tile := origin + size - Vector2i.ONE
	return map_to_world(bottom_tile) + Vector2(0.0, tile_height * 0.5)

func world_to_map(world_pos: Vector2) -> Vector2i:
	if _island_placement_adapter:
		var hit: Dictionary = _island_placement_adapter.art_to_global(world_pos / ISLAND_SCALE + ISLAND_ART_SIZE * 0.5)
		return hit.get("cell", INVALID_GRID)
	var half_w: float = tile_width * 0.5
	var half_h: float = tile_height * 0.5
	var gx: float = (world_pos.x / half_w + world_pos.y / half_h) * 0.5
	var gy: float = (world_pos.y / half_h - world_pos.x / half_w) * 0.5
	return Vector2i(int(floor(gx)), int(floor(gy)))

# --- SIMULATED PVP BASE SCOUTING MODE ---
func enter_pvp_scout_mode(rival_name: String, rival_buildings: Array[Dictionary]) -> void:
	exit_pvp_scout_mode(false)

	var bm: BuildingManager = get_node_or_null("BuildingManager") as BuildingManager
	if bm:
		bm.visible = false
	if ground_image:
		ground_image.modulate = Color(1.0, 0.88, 0.90, 1.0)

	pvp_scout_container = Node2D.new()
	pvp_scout_container.name = "PvPScoutContainer"
	pvp_scout_container.y_sort_enabled = true
	add_child(pvp_scout_container)

	for b_info in rival_buildings:
		var scene_name: String = str(b_info.get("scene", "GoldMine"))
		var cell: Vector2i = b_info.get("cell", Vector2i.ZERO)
		var scene_path: String = "res://Scenes/Buildings/%s.tscn" % scene_name
		if ResourceLoader.exists(scene_path):
			var p_scn: PackedScene = load(scene_path) as PackedScene
			if p_scn:
				var inst: Node2D = p_scn.instantiate() as Node2D
				inst.set_script(null)
				inst.position = map_to_world(cell)
				inst.z_index = cell.x + cell.y + 4
				var tag := Label.new()
				tag.text = "[%s] %s Lv.%d" % [rival_name, scene_name, int(b_info.get("level", 2))]
				tag.position = Vector2(-75.0, -78.0)
				tag.add_theme_font_size_override("font_size", 12)
				tag.add_theme_color_override("font_color", Color("ff8c8c"))
				tag.add_theme_color_override("font_shadow_color", Color.BLACK)
				tag.add_theme_constant_override("shadow_offset_x", 1)
				tag.add_theme_constant_override("shadow_offset_y", 1)
				inst.add_child(tag)
				pvp_scout_container.add_child(inst)

	if camera:
		camera.position = Vector2.ZERO

func exit_pvp_scout_mode(restore_tint: bool = true) -> void:
	if pvp_scout_container and is_instance_valid(pvp_scout_container):
		pvp_scout_container.queue_free()
		pvp_scout_container = null
	var bm: BuildingManager = get_node_or_null("BuildingManager") as BuildingManager
	if bm:
		bm.visible = true
	if restore_tint and ground_image:
		ground_image.modulate = Color.WHITE

func _draw() -> void:
	# The grid and footprint are only visible while placing or moving a building.
	# Normal mode remains clean, including when the pointer crosses the map.
	if _show_footprint and _footprint_size.x > 0 and _footprint_size.y > 0:
		_draw_placement_grid()
		_draw_footprint_overlay()

# Geometry is stable for a loaded layout; cache it once rather than
# recomputing hundreds of diamonds whenever the placement cursor moves.
func _rebuild_island_grid_cache() -> void:
	if not is_inside_tree():
		return
	_island_grid_line_segments.clear()
	if not _island_placement_adapter:
		return
	for island: Dictionary in _island_grids:
		var base: Vector2i = island["global_origin"]
		var size: Vector2i = island["size"]
		for x in range(size.x):
			for y in range(size.y):
				var cell: Vector2i = base + Vector2i(x, y)
				if not is_footprint_on_map(cell, Vector2i.ONE):
					continue
				var pts: PackedVector2Array = _get_diamond_points(map_to_world(cell))
				for edge in range(4):
					_island_grid_line_segments.append(pts[edge])
					_island_grid_line_segments.append(pts[(edge + 1) % 4])

func _draw_placement_grid() -> void:
	if _island_placement_adapter:
		if not _island_grid_line_segments.is_empty():
			draw_multiline(_island_grid_line_segments, Color(0.77, 0.91, 1.0, 0.30), 1.0, true)
		return
	# Draw grid-line families, rather than one polygon per tile. This keeps
	# redraws inexpensive as the building ghost moves across the map.
	var top_offset := Vector2(0.0, -tile_height * 0.5)
	var left_offset := Vector2(-tile_width * 0.5, 0.0)
	var right_offset := Vector2(tile_width * 0.5, 0.0)
	var line_color := Color(0.77, 0.91, 1.0, 0.30)
	for k in range(-map_radius, map_radius + 2):
		draw_line(map_to_world(Vector2i(k, -map_radius)) + top_offset,
			map_to_world(Vector2i(k, map_radius)) + left_offset, line_color, 1.0, true)
		draw_line(map_to_world(Vector2i(-map_radius, k)) + top_offset,
			map_to_world(Vector2i(map_radius, k)) + right_offset, line_color, 1.0, true)

func _draw_footprint_overlay() -> void:
	if _island_placement_adapter and not is_footprint_on_map(_footprint_origin, Vector2i.ONE):
		return
	var fill_col: Color = Color(0.18, 0.92, 0.42, 0.34) if _footprint_valid else Color(0.96, 0.24, 0.24, 0.38)
	var line_col: Color = Color(0.35, 1.0, 0.58, 0.95) if _footprint_valid else Color(1.0, 0.38, 0.38, 0.95)
	if _footprint_crowded:
		fill_col = Color(1.0, 0.65, 0.12, 0.35)
		line_col = Color(1.0, 0.78, 0.28, 0.95)

	for dx in range(_footprint_size.x):
		for dy in range(_footprint_size.y):
			var cell := Vector2i(_footprint_origin.x + dx, _footprint_origin.y + dy)
			var center: Vector2 = map_to_world(cell)
			if _island_placement_adapter:
				var corner: Dictionary = _island_placement_adapter.footprint_art_corner(_footprint_origin, Vector2i(dx, dy))
				if corner.is_empty():
					continue
				center = (corner["point"] - ISLAND_ART_SIZE * 0.5) * ISLAND_SCALE + Vector2(0, tile_height * 0.5)
			var pts: PackedVector2Array = _get_diamond_points(center)
			draw_colored_polygon(pts, fill_col)
			var outline_pts: PackedVector2Array = pts.duplicate()
			outline_pts.append(pts[0])
			draw_polyline(outline_pts, line_col, 2.0, true)

func _draw_grass_tile(cell: Vector2i) -> void:
	var center: Vector2 = map_to_world(cell)
	var pts: PackedVector2Array = _get_diamond_points(center)

	var col: Color = grass_color if ((cell.x + cell.y) % 2 == 0) else grass_alt_color
	if col.a > 0.0:
		draw_colored_polygon(pts, col)

	if grass_border_color.a > 0.0:
		var outline_pts: PackedVector2Array = pts.duplicate()
		outline_pts.append(pts[0])
		draw_polyline(outline_pts, grass_border_color, 1.0)

func _draw_hover_overlay(cell: Vector2i) -> void:
	var center: Vector2 = map_to_world(cell)
	var pts: PackedVector2Array = _get_diamond_points(center)

	if hover_fill_color.a > 0.0:
		draw_colored_polygon(pts, hover_fill_color)

	var outline_pts: PackedVector2Array = pts.duplicate()
	outline_pts.append(pts[0])
	draw_polyline(outline_pts, hover_outline_color, hover_outline_width, true)

func _get_diamond_points(center: Vector2) -> PackedVector2Array:
	var half_w: float = tile_width * 0.5
	var half_h: float = tile_height * 0.5
	return PackedVector2Array([
		Vector2(center.x, center.y - half_h),
		Vector2(center.x + half_w, center.y),
		Vector2(center.x, center.y + half_h),
		Vector2(center.x - half_w, center.y)
	])
