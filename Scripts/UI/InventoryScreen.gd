extends Control
## Inventory presentation and store/placement entry points. Engine and
## disposable-save verification are still required before release.
const LibraryVFX = preload("res://Scripts/UI/VFXOneShot.gd")
const DNA = preload("res://Scripts/World/BreedDnaItems.gd")
const Shop = preload("res://Scripts/UI/ShopData.gd")
const Visuals = preload("res://Scripts/Mutants/MutantVisuals.gd")
const GeneArt = preload("res://Scripts/World/HabitatGeneLight.gd")
const CardFX = preload("res://Scripts/UI/InventoryCardFX.gd")
const BACKGROUND = preload("res://Assets/UI/Inventory/LarvaPortraitBackground.png")
const PORTRAIT_SHADER = preload("res://Scripts/Shaders/BlackKeyAlpha.gdshader")
const BUTTON_ART = preload("res://Assets/UI/Inventory/filter_button.png")
const OUTER_FRAME = preload("res://Assets/UI/Inventory/inventory_outer_frame.png")
const GENE_SOCKET = preload("res://Assets/UI/Inventory/Cards/gene_socket.png")
const FRAMES := {
	"Common": preload("res://Assets/UI/Inventory/Cards/card_frame_common.png"),
	"Rare": preload("res://Assets/UI/Inventory/Cards/card_frame_rare.png"),
	"Epic": preload("res://Assets/UI/Inventory/Cards/card_frame_epic.png"),
	"Legendary": preload("res://Assets/UI/Inventory/Cards/card_frame_legendary.png"),
}
const COLORS := {"Common": Color("4ca9ff"), "Rare": Color("ff9e36"), "Epic": Color("c46cff"), "Legendary": Color("ff4545")}
const SAFE_ITEMS := ["speed_potion", "gold_booster", "xp_tome", "gem_pouch"]
var initial_category := "ALL"
var target_larva_machine: Node
var _targeted_larva_machine := false
var _filter := "ALL"
var _selected := ""
var _list: GridContainer
var _detail: VBoxContainer
var _status: Label
var _filters: HBoxContainer
var _split: BoxContainer
var _heading: Label
var _larva_visual: TextureRect
var _clock := 0.0
var _closing := false

func _ready() -> void:
	_targeted_larva_machine = target_larva_machine != null
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	LibraryVFX.screen_accent(self, "panel", 1)
	get_viewport().size_changed.connect(_update_layout)
	_update_layout()
	GameManager.inventory_changed.connect(_inventory_changed)
	_set_filter(initial_category if initial_category in ["ALL", "LARVAE", "BUILDINGS", "DECORATIONS", "ITEMS"] else "ALL")
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.22)

func _exit_tree() -> void:
	if get_viewport() and get_viewport().size_changed.is_connected(_update_layout):
		get_viewport().size_changed.disconnect(_update_layout)
	if GameManager.inventory_changed.is_connected(_inventory_changed):
		GameManager.inventory_changed.disconnect(_inventory_changed)

func _process(delta: float) -> void:
	_clock = fposmod(_clock + maxf(delta, 0.0), 300.0)
	if is_instance_valid(_larva_visual):
		_larva_visual.position.y = 185.0 + sin(_clock * 1.8) * 4.0

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close_inventory()

func _close_inventory() -> void:
	if _closing:
		return
	_closing = true
	# Block repeat interactions until the dismissal completes.
	var focus: Control = get_viewport().gui_get_focus_owner()
	if focus:
		focus.release_focus()
	var blocker := Control.new()
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(blocker)
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	LibraryVFX.screen_accent(self, "panel", 2)
	var tween := create_tween()
	tween.tween_interval(0.28)
	tween.tween_property(self, "modulate:a", 0.0, 0.20)
	tween.tween_callback(queue_free)

func _style(border: Color, bg := Color("101a2a"), padding := 12) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(2)
	box.set_corner_radius_all(10)
	box.set_content_margin_all(padding)
	return box

func _label(text: String, font_size := 16, color := Color("e6e4df")) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return result

func _inventory_frame_style() -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = OUTER_FRAME
	style.set_texture_margin(SIDE_LEFT, 55.0)
	style.set_texture_margin(SIDE_RIGHT, 55.0)
	style.set_texture_margin(SIDE_TOP, 52.0)
	style.set_texture_margin(SIDE_BOTTOM, 52.0)
	style.set_content_margin_all(32.0)
	return style

func _button_style(tint: Color) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = BUTTON_ART
	style.modulate_color = tint
	style.set_texture_margin(SIDE_LEFT, 30.0)
	style.set_texture_margin(SIDE_RIGHT, 30.0)
	style.set_texture_margin(SIDE_TOP, 14.0)
	style.set_texture_margin(SIDE_BOTTOM, 14.0)
	style.set_content_margin_all(10)
	return style

func _button(text: String) -> Button:
	var button: Button = preload("res://Scripts/UI/InventoryTooltipButton.gd").new()
	button.text = text
	button.custom_minimum_size.y = 48
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", Color("f4e3be"))
	button.add_theme_stylebox_override("normal", _button_style(Color.WHITE))
	button.add_theme_stylebox_override("hover", _button_style(Color(1.23, 1.13, 0.88)))
	button.add_theme_stylebox_override("pressed", _button_style(Color(0.75, 0.82, 1.0)))
	button.add_theme_stylebox_override("focus", _style(Color("ffe2a4"), Color(0, 0, 0, 0), 7))
	button.add_theme_stylebox_override("disabled", _button_style(Color(0.5, 0.5, 0.55, 0.65)))
	return button

func _update_layout() -> void:
	if not _split or not _heading:
		return
	var width: float = get_viewport_rect().size.x
	_split.vertical = width < 760.0
	if _list:
		_list.columns = 2 if width >= 1050.0 or (width >= 560.0 and width < 760.0) else 1
	_heading.add_theme_font_size_override("font_size", 18 if width < 600.0 else 25)

func _build() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.015, 0.035, 0.94)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 16)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", _inventory_frame_style())
	margin.add_child(frame)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	frame.add_child(body)
	var top := HBoxContainer.new()
	body.add_child(top)
	_heading = _label("INVENTORY  ✦  THE VAULT", 25, Color("f5d79c"))
	_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_heading)
	var close := _button("CLOSE")
	close.pressed.connect(_close_inventory)
	top.add_child(close)
	var filter_scroll := ScrollContainer.new()
	filter_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	filter_scroll.custom_minimum_size.y = 58
	body.add_child(filter_scroll)
	_filters = HBoxContainer.new()
	_filters.add_theme_constant_override("separation", 6)
	filter_scroll.add_child(_filters)
	for category in ["ALL", "LARVAE", "BUILDINGS", "DECORATIONS", "ITEMS"]:
		var button := _button(category)
		var icons := {"ALL": "res://Assets/UI/Navigation/Inventory.svg", "LARVAE": "res://Assets/UI/Theme/Icon_Cat_Larvae.png", "BUILDINGS": "res://Assets/UI/Icons/Icon_Build_Hammer.png", "DECORATIONS": "res://Assets/UI/Theme/Icon_Cat_Decor.png", "ITEMS": "res://Assets/Items/BreedDNA/BreedDNA_10.png"}
		button.set_meta("category", category)
		button.icon = load(icons[category]) as Texture2D
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 26)
		button.mouse_entered.connect(_filter_hover.bind(button))
		button.pressed.connect(_filter_pressed.bind(category, button))
		_filters.add_child(button)
	_split = BoxContainer.new()
	_split.add_theme_constant_override("separation", 12)
	_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_split)
	var list_scroll := ScrollContainer.new()
	list_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	_split.add_child(list_scroll)
	_list = GridContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("h_separation", 8)
	_list.add_theme_constant_override("v_separation", 8)
	list_scroll.add_child(_list)
	var detail_scroll := ScrollContainer.new()
	detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	_split.add_child(detail_scroll)
	_detail = VBoxContainer.new()
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.add_theme_constant_override("separation", 9)
	detail_scroll.add_child(_detail)
	_status = _label("Select an item to see its details.", 14, Color("b9cee1"))
	body.add_child(_status)

func _filter_hover(button: Button) -> void:
	LibraryVFX.button_accent(button, "interaction", 0)

func _filter_pressed(category: String, button: Button) -> void:
	_set_filter(category)
	LibraryVFX.button_accent(button, "interaction", 1)
	LibraryVFX.button_accent(button, "tab", 0)

func _set_filter(category: String) -> void:
	_filter = category
	_status.text = ""
	for child in _filters.get_children():
		if child is Button:
			child.add_theme_stylebox_override("normal", _button_style(Color(1.25, 1.1, 0.75) if child.get_meta("category", "") == category else Color.WHITE))
	_selected = ""
	_refresh_list()

func _stored_entry(id: String) -> Dictionary:
	if not id.begins_with("stored:") or not GameManager.stored_buildings is Array:
		return {}
	var identity := id.trim_prefix("stored:")
	var found: Dictionary = {}
	for entry in GameManager.stored_buildings:
		if entry is Dictionary and entry.get("storage_id") == identity and entry.get("building") is Dictionary:
			if not found.is_empty():
				return {}
			found = entry
	return found

func _count(id: String) -> int:
	if id.begins_with("stored:"):
		return 1 if not _stored_entry(id).is_empty() else 0
	return GameManager.get_inventory_count(id)

func _category(id: String) -> String:
	if id.begins_with("stored:"):
		var entry := _stored_entry(id)
		return "DECORATIONS" if entry.get("is_decoration", false) else "BUILDINGS"
	if id.begins_with("larva:"):
		return "LARVAE"
	if id.begins_with("building:"):
		return "BUILDINGS"
	if id.begins_with("decoration:"):
		return "DECORATIONS"
	return "ITEMS"

func _name(id: String) -> String:
	if id.begins_with("stored:"):
		var entry := _stored_entry(id)
		var data: Dictionary = entry.get("building", {})
		return "%s · Lv.%d" % [str(data.get("building_name", "Unknown building")), int(data.get("current_level", 1))]
	if id.begins_with("larva:"):
		var data: Dictionary = GameManager.mutant_catalog.get(id.trim_prefix("larva:"), {})
		return "%s larva" % str(data.get("name", "Unknown"))
	var dna: Dictionary = DNA.item_data(id)
	if not dna.is_empty():
		return str(dna.get("name", id))
	return id.replace("building:", "").replace("decoration:", "").replace("_", " ").capitalize()

func _building_icon(scene_name: String) -> Texture2D:
	if scene_name == "CityPath" and ResourceLoader.exists("res://Assets/Decor/CityPath.png"):
		return load("res://Assets/Decor/CityPath.png") as Texture2D
	for entry in Shop.BUILDING_CARDS:
		if str(entry.get("scene", "")) == scene_name:
			var art := Shop.building_art(str(entry.get("art", "")))
			if ResourceLoader.exists(art):
				return load(art) as Texture2D
	var fallback := "res://Assets/UI/ShopKit/Building_%s.png" % scene_name
	if ResourceLoader.exists(fallback):
		return load(fallback) as Texture2D
	return load("res://Assets/UI/Icons/Icon_Build_Hammer.png") as Texture2D

func _icon_for(id: String) -> Texture2D:
	if id.begins_with("stored:"):
		var entry := _stored_entry(id)
		var record: Dictionary = entry.get("building", {})
		return _building_icon(str(record.get("building_name", "")))
	if id.begins_with("building:"):
		return _building_icon(id.trim_prefix("building:"))
	var info: Dictionary = DNA.item_data(id)
	if not info.is_empty():
		var dna_path := str(info.get("icon", ""))
		return load(dna_path) as Texture2D if ResourceLoader.exists(dna_path) else null
	if id.begins_with("larva:"):
		for entry in Shop.MUTANT_CARDS:
			if str(entry.get("id", "")) == id.trim_prefix("larva:"):
				var path := Shop.theme_art(str(entry.get("larva", "")))
				return load(path) as Texture2D if ResourceLoader.exists(path) else null
	return null

func _inventory_changed() -> void:
	_refresh_list()

func _refresh_list() -> void:
	if not _list:
		return
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var keys: Array = []
	for key in GameManager.inventory.keys():
		if key is String:
			keys.append(key)
	if GameManager.stored_buildings is Array:
		for entry in GameManager.stored_buildings:
			if entry is Dictionary and entry.get("storage_id") is String and not entry.storage_id.is_empty() and entry.get("building") is Dictionary:
				keys.append("stored:" + entry.storage_id)
	keys.sort()
	var shown := 0
	for value in keys:
		var id := str(value)
		var raw: Variant = _count(id) if id.begins_with("stored:") else GameManager.inventory.get(value)
		if not (raw is int or raw is float) or float(raw) <= 0 or not is_finite(float(raw)):
			continue
		if _filter != "ALL" and _category(id) != _filter:
			continue
		shown += 1
		var button := _button("%s   × %d" % [_name(id), int(raw)])
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(180, 72)
		button.clip_text = true
		button.tooltip_text = _name(id)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if id == _selected:
			button.add_theme_stylebox_override("normal", _button_style(Color(1.25, 1.1, 0.75)))
		button.icon = _icon_for(id)
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 38)
		button.pressed.connect(_select.bind(id))
		_list.add_child(button)
	if shown == 0:
		var empty := _label("No items in this category yet.", 16, Color("9cabb9"))
		empty.custom_minimum_size.x = 220
		_list.add_child(empty)
	if not _selected.is_empty() and _count(_selected) <= 0:
		_selected = ""
	_refresh_detail()

func _select(id: String) -> void:
	_selected = id
	_status.text = ""
	_refresh_list()

func _refresh_detail() -> void:
	_larva_visual = null
	for child in _detail.get_children():
		_detail.remove_child(child)
		child.queue_free()
	if _selected.is_empty():
		_detail.add_child(_label("Choose an item from the vault.", 18, Color("bdcbd8")))
		return
	var id := _selected
	if id.begins_with("stored:"):
		_show_stored(id)
		return
	if id.begins_with("larva:"):
		_show_larva(id.trim_prefix("larva:"))
		return
	_detail.add_child(_label(_name(id), 22, Color("f3d49a")))
	_detail.add_child(_label("Owned: %d" % GameManager.get_inventory_count(id)))
	var dna: Dictionary = DNA.item_data(id)
	if not dna.is_empty():
		var icon := TextureRect.new()
		icon.texture = load(str(dna.icon)) as Texture2D
		icon.custom_minimum_size = Vector2(120, 120)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_detail.add_child(icon)
		_detail.add_child(_label("Select a mutant in the Roster or Breeder to use this DNA."))
	elif id.begins_with("building:"):
		_detail.add_child(_label("Level 1 building item. Town Hall requirements and building limits still apply."))
		var place := _button("PLACE ON MAP")
		place.pressed.connect(_place_legacy_building.bind(id.trim_prefix("building:")))
		_detail.add_child(place)
	elif id in SAFE_ITEMS:
		var use := _button("USE")
		use.pressed.connect(_use_item.bind(id))
		_detail.add_child(use)
	else:
		_detail.add_child(_label("This item has no available action yet."))

func _place_legacy_building(scene_name: String) -> void:
	var hud := get_parent()
	var world := hud.get_parent() if hud else null
	var shop := world.get_node_or_null("ShopUI") if world else null
	var manager := world.get_node_or_null("BuildingManager") as BuildingManager if world else null
	if not shop or not manager or not shop.has_method("_begin_building_placement"):
		_status.text = "Building placement is unavailable."
		return
	if manager.is_placing or manager.is_moving:
		_status.text = "Finish the current placement first."
		return
	shop.call("_begin_building_placement", scene_name, 1)
	if manager.is_placing and manager.current_ghost:
		LibraryVFX.world_inventory_pickup(manager.current_ghost)
		queue_free()
	else:
		_status.text = "Could not start placement; check your Town Hall and building limits."

func _show_stored(id: String) -> void:
	var entry := _stored_entry(id)
	if entry.is_empty():
		_detail.add_child(_label("This building is no longer available."))
		return
	var state: Dictionary = entry.building
	_detail.add_child(_label(_name(id), 22, Color("f3d49a")))
	var artwork := TextureRect.new()
	artwork.texture = _building_icon(str(state.get("building_name", "")))
	artwork.custom_minimum_size = Vector2(0, 140)
	artwork.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	artwork.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_detail.add_child(artwork)
	_detail.add_child(_label("Decoration" if entry.get("is_decoration", false) else "Building"))
	_detail.add_child(_label("Footprint: %d × %d  ·  Stored gold: %d" % [int(state.get("size_x", 0)), int(state.get("size_y", 0)), int(state.get("stored_gold", 0))]))
	var place := _button("PLACE ON MAP")
	place.pressed.connect(_place_stored.bind(str(entry.storage_id)))
	_detail.add_child(place)

func _place_stored(identity: String) -> void:
	var hud := get_parent()
	var world := hud.get_parent() if hud else null
	var manager := world.get_node_or_null("BuildingManager") as BuildingManager if world else null
	if not manager or not manager.start_stored_placement(identity):
		_status.text = "Cannot start placement. Check the map and stored building."
		return
	if is_instance_valid(manager.current_ghost):
		LibraryVFX.world_inventory_pickup(manager.current_ghost)
	queue_free()

func _show_larva(identity: String) -> void:
	var data: Dictionary = GameManager.mutant_catalog.get(identity, {})
	if data.is_empty():
		_detail.add_child(_label("Larva information unavailable."))
		return
	var rarity := str(data.get("rarity", "Common"))
	var tint: Color = COLORS.get(rarity, Color.WHITE)
	_detail.add_child(_label("%s  ·  %s" % [str(data.get("name", "Mutant")), rarity.to_upper()], 22, tint))
	var center := CenterContainer.new()
	_detail.add_child(center)
	var card := Control.new()
	card.custom_minimum_size = Vector2(235, 360)
	card.clip_contents = true
	center.add_child(card)
	card.modulate.a = 0.0
	card.create_tween().tween_property(card, "modulate:a", 1.0, 0.28)
	var background := TextureRect.new()
	background.texture = BACKGROUND
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	card.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var prefix: String = Visuals.resolve(identity, str(data.get("sheet_prefix", "")), str(data.get("name", "")))
	if prefix != "Unrigged" and Visuals.ENTRIES.has(prefix):
		var portrait := TextureRect.new()
		portrait.texture = Visuals.portrait(prefix)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.modulate = Color(1, 1, 1, 0.78)
		var key_material := ShaderMaterial.new()
		key_material.shader = PORTRAIT_SHADER
		portrait.material = key_material
		portrait.position = Vector2(30, 45)
		portrait.size = Vector2(175, 210)
		card.add_child(portrait)
	_larva_visual = TextureRect.new()
	_larva_visual.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_larva_visual.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_larva_visual.position = Vector2(62, 185)
	_larva_visual.size = Vector2(110, 125)
	for entry in Shop.MUTANT_CARDS:
		if str(entry.get("id", "")) == identity:
			var path := Shop.theme_art(str(entry.get("larva", "")))
			if ResourceLoader.exists(path):
				_larva_visual.texture = load(path) as Texture2D
			break
	card.add_child(_larva_visual)
	if _larva_visual.texture == null:
		var missing := _label("LARVA ART UNAVAILABLE", 12, Color("f4dbac"))
		missing.position = Vector2(22, 280)
		card.add_child(missing)
	var frame := TextureRect.new()
	frame.texture = FRAMES.get(rarity, FRAMES["Common"])
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fx := CardFX.new()
	fx.tint = tint
	card.add_child(fx)
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var genes: Variant = data.get("genes", [])
	if genes is Array and not genes.is_empty():
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		_detail.add_child(row)
		for gene in genes:
			var circle := Control.new()
			circle.custom_minimum_size = Vector2(46, 46)
			circle.tooltip_text = str(gene)
			row.add_child(circle)
			var icon := TextureRect.new()
			icon.texture = GeneArt.GLYPHS.get(str(gene))
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon.position = Vector2(9, 9)
			icon.size = Vector2(28, 28)
			circle.add_child(icon)
			var ring := TextureRect.new()
			ring.texture = GENE_SOCKET
			ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ring.size = Vector2(46, 46)
			circle.add_child(ring)
	_detail.add_child(_label("Owned: %d · Incubates in the larva machine" % GameManager.get_inventory_count("larva:" + identity), 15))
	var place := _button("ADD TO LARVA MACHINE")
	place.pressed.connect(_place_larva.bind(identity))
	_detail.add_child(place)

func _place_larva(identity: String) -> void:
	var machines: Array = []
	if _targeted_larva_machine:
		if is_instance_valid(target_larva_machine) and target_larva_machine in GameManager.placed_buildings and not bool(target_larva_machine.get("is_ghost")) and target_larva_machine.has_method("try_add_larva"):
			machines.append(target_larva_machine)
	else:
		for building in GameManager.placed_buildings:
			if is_instance_valid(building) and not building.is_ghost and building.has_method("try_add_larva"):
				machines.append(building)
	if machines.size() != 1:
		_status.text = "A single placed larva machine is required."
		LibraryVFX.screen_accent(self, "inventory", 0)
		return
	var result: Dictionary = machines[0].call("try_add_larva", identity)
	if result.get("ok", false):
		LibraryVFX.screen_accent(self, "inventory", 3)
		_status.text = "Larva placed in the larva machine."
		if not result.get("primary_written", false):
			_status.text += " Primary save failed; backup written."
	else:
		LibraryVFX.screen_accent(self, "inventory", 0)
		_status.text = "Could not place larva: %s" % str(result.get("reason", "unavailable"))

func _use_item(id: String) -> void:
	if id in SAFE_ITEMS and GameManager.get_inventory_count(id) > 0:
		var message: String = GameManager.use_inventory_item(id)
		_status.text = message if not message.is_empty() else "This item cannot be used right now."
