extends RefCounted
## Short presentation accents with one live instance per channel and owner.
## Studies supply native samplers with their own capability checks and fallback.
const BuildingStudy = preload("res://Scripts/UI/VFXBuildingStudy.gd")
const BreedingStudy = preload("res://Scripts/UI/VFXBreedingStudy.gd")
const InteractionStudy = preload("res://Scripts/UI/VFXInteractionStudy.gd")
const InventoryStudy = preload("res://Scripts/UI/VFXInventoryUIStudy.gd")
const PanelStudy = preload("res://Scripts/UI/VFXPanelStudy.gd")
const RewardStudy = preload("res://Scripts/UI/VFXRewardStudy.gd")
const ProgressionStudy = preload("res://Scripts/UI/VFXProgressionStudy.gd")
const AmbientStudy = preload("res://Scripts/UI/VFXAmbientStudy.gd")
const StatusStudy = preload("res://Scripts/UI/VFXStatusStudy.gd")

static func world_building(owner: Node2D, style: int) -> void:
	if not is_instance_valid(owner) or not owner.is_inside_tree() or style < 0 or style > 9:
		return
	var old: Node = owner.get_node_or_null("LibraryWorldAccent")
	if old:
		old.free()
	var fx: Control = BuildingStudy.new()
	fx.name = "LibraryWorldAccent"
	fx.set("style", style)
	fx.set("show_reference", false)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.z_index = 12
	fx.modulate.a = 0.7
	fx.size = Vector2(280, 280)
	fx.position = Vector2(-140, -190)
	owner.add_child(fx)
	_dispose_after(fx, BuildingStudy.DURATION)

static func world_breeding(owner: Node2D, style: int) -> void:
	if not is_instance_valid(owner) or not owner.is_inside_tree() or style < 0 or style > 9:
		return
	var old: Node = owner.get_node_or_null("LibraryBreedingAccent")
	if old:
		old.free()
	var fx: Control = BreedingStudy.new()
	fx.name = "LibraryBreedingAccent"
	fx.set("style", style)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.z_index = 12
	fx.modulate.a = 0.7
	fx.size = Vector2(280, 280)
	fx.position = Vector2(-140, -190)
	owner.add_child(fx)
	_dispose_after(fx, BreedingStudy.DURATION)

static func breeding_stage(stage: Control, style: int, channel: String = "LibraryBreedingAccent") -> void:
	if not is_instance_valid(stage) or not stage.is_inside_tree() or style < 0 or style > 9:
		return
	var old: Node = stage.get_node_or_null(channel)
	if old:
		old.free()
	var fx: Control = BreedingStudy.new()
	fx.name = channel
	fx.set("style", style)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.modulate.a = 0.7
	stage.add_child(fx)
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dispose_after(fx, BreedingStudy.DURATION)

# Follow the actual placement ghost after picking a building from inventory.
# This visual does not consume or place an item and is freed with the ghost.
static func world_inventory_pickup(owner: Node2D) -> void:
	if not is_instance_valid(owner) or not owner.is_inside_tree():
		return
	_replace(owner, "LibraryInventoryPickup")
	var fx: Control = InventoryStudy.new()
	fx.name = "LibraryInventoryPickup"
	fx.set("style", 2)
	fx.set("show_reference", false)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.modulate.a = 0.6
	fx.z_index = 12
	fx.size = Vector2(280, 280)
	fx.position = Vector2(-140, -190)
	owner.add_child(fx)
	_dispose_after(fx, InventoryStudy.DURATION)

# Visual flourish for a real displayed mutant after a committed habitat assignment.
# Position/size are habitat-local, so rig scaling does not scale the cue twice.
static func world_arrival(owner: Node2D, center: Vector2, side: float) -> void:
	if not is_instance_valid(owner) or not owner.is_inside_tree() or not is_finite(side):
		return
	_replace(owner, "LibraryMutantArrival")
	var fx: Control = AmbientStudy.new()
	fx.name = "LibraryMutantArrival"
	fx.set("style", 9)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.modulate.a = 0.45
	fx.z_index = 12
	fx.size = Vector2.ONE * clampf(side, 60.0, 300.0)
	fx.position = center - fx.size * Vector2(0.5, 0.51)
	owner.add_child(fx)
	_dispose_after(fx, AmbientStudy.DURATION)

# At most one accent of each status per fighter, owned by the combat FX layer.
# The model emits the event; this method never applies or extends a status.
static func combat_status(layer: Node2D, fighter: CombatSpriteAnimator, style: int, speed: float) -> void:
	if not is_instance_valid(layer) or not layer.is_inside_tree() or not is_instance_valid(fighter) or style not in [0, 1, 2, 3, 4, 5, 6, 7, 8]:
		return
	var name: String = "LibraryStatus_%d_%d" % [fighter.get_instance_id(), style]
	_replace(layer, name)
	var fx: Control = StatusStudy.new()
	fx.name = name
	fx.set("style", style)
	var rate: float = clampf(speed, 0.5, 2.0) if is_finite(speed) else 1.0
	fx.set("playback_speed", rate)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.modulate.a = 0.6
	var height: float = clampf(fighter.get_world_visual_height(), 40.0, 500.0)
	var side: float = height * 1.45
	fx.size = Vector2.ONE * side
	var center: Vector2 = fighter.global_position + Vector2(0.0, -height * 0.52)
	fx.position = layer.to_local(center) - fx.size * Vector2(0.5, 0.53)
	layer.add_child(fx)
	_dispose_after(fx, StatusStudy.DURATION / rate)

# Centered on an actual button; never inserts children into a layout container.
static func button_accent(button: Button, category: String, style: int) -> void:
	if not is_instance_valid(button) or not button.is_inside_tree() or button.disabled:
		return
	var fx: Control
	var duration: float
	if category == "interaction" and style in [0, 1]:
		fx = InteractionStudy.new()
		fx.set("show_reference", false)
		duration = InteractionStudy.DURATION
	elif category == "tab" and style == 0:
		fx = PanelStudy.new()
		fx.set("show_reference", false)
		duration = PanelStudy.DURATION
	elif category == "selection" and style == 2:
		fx = AmbientStudy.new()
		fx.set("show_reference", false)
		duration = AmbientStudy.DURATION
	elif category == "node" and style in [3, 4]:
		fx = AmbientStudy.new()
		duration = AmbientStudy.DURATION
	else:
		return
	var channel: String = "LibraryButtonAccent_" + category
	_replace(button, channel)
	fx.name = channel
	fx.set("style", style)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.modulate.a = 0.55
	button.add_child(fx)
	fx.set_anchors_preset(Control.PRESET_CENTER)
	fx.offset_left = -110.0
	fx.offset_top = -110.0
	fx.offset_right = 110.0
	fx.offset_bottom = 110.0
	_dispose_after(fx, duration)

# Full-area layers belong to a regular Control (not a Container). The caller
# positions the layer below important text, portraits and input controls.
static func screen_accent(owner: Control, category: String, style: int) -> Control:
	if not is_instance_valid(owner) or not owner.is_inside_tree():
		return null
	var fx: Control
	var duration: float
	if category == "panel" and style in [1, 2]:
		fx = PanelStudy.new()
		fx.set("show_reference", false)
		duration = PanelStudy.DURATION
	elif category == "confirmation" and style == 2:
		fx = InteractionStudy.new()
		fx.set("show_reference", false)
		duration = InteractionStudy.DURATION
	elif category == "reward" and style in [0, 1, 2]:
		fx = RewardStudy.new()
		duration = RewardStudy.DURATION
	elif category == "result" and style in [6, 7]:
		fx = AmbientStudy.new()
		duration = AmbientStudy.DURATION
	elif category == "daily_offer" and style == 6:
		fx = ProgressionStudy.new()
		fx.set("show_reference", false)
		duration = ProgressionStudy.DURATION
	elif category == "progression" and style in [0, 1, 2, 3, 4, 5]:
		fx = ProgressionStudy.new()
		duration = ProgressionStudy.DURATION
	elif category == "inventory" and style in [0, 1, 3]:
		fx = InventoryStudy.new()
		fx.set("show_reference", false)
		duration = InventoryStudy.DURATION
	else:
		return null
	_replace(owner, "LibraryScreenAccent")
	fx.name = "LibraryScreenAccent"
	fx.set("style", style)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.modulate.a = 0.55
	owner.add_child(fx)
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dispose_after(fx, duration)
	return fx

static func _replace(owner: Node, name: String) -> void:
	var old: Node = owner.get_node_or_null(name)
	if old:
		old.free()

static func _dispose_after(fx: Control, duration: float) -> void:
	var tween: Tween = fx.create_tween()
	tween.tween_interval(duration)
	tween.tween_callback(fx.queue_free)
