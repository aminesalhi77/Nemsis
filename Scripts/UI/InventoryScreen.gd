extends Control
## Inventory presentation. Stored-building placement is deliberately not offered
## until its save/restore transaction is implemented and reviewed.
const DNA = preload("res://Scripts/World/BreedDnaItems.gd")
const Shop = preload("res://Scripts/UI/ShopData.gd")
const Visuals = preload("res://Scripts/Mutants/MutantVisuals.gd")
const GeneArt = preload("res://Scripts/World/HabitatGeneLight.gd")
const CardFX = preload("res://Scripts/UI/InventoryCardFX.gd")
const BACKGROUND = preload("res://Assets/UI/Inventory/LarvaPortraitBackground.png")
const PORTRAIT_SHADER = preload("res://Scripts/Shaders/BlackKeyAlpha.gdshader")
const COLORS := {"Common": Color("4ca9ff"), "Rare": Color("ff9e36"), "Epic": Color("c46cff"), "Legendary": Color("ff4545")}
const SAFE_ITEMS := ["speed_potion", "gold_booster", "xp_tome", "gem_pouch"]
var _filter := "ALL"
var _selected := ""
var _list: VBoxContainer
var _detail: VBoxContainer
var _status: Label
var _filters: HBoxContainer
var _larva_visual: TextureRect
var _clock := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	GameManager.inventory_changed.connect(_inventory_changed)
	_refresh_list()

func _exit_tree() -> void:
	if GameManager.inventory_changed.is_connected(_inventory_changed):
		GameManager.inventory_changed.disconnect(_inventory_changed)

func _process(delta: float) -> void:
	_clock = fposmod(_clock + maxf(delta, 0.0), 300.0)
	if is_instance_valid(_larva_visual):
		_larva_visual.position.y = 145.0 + sin(_clock * 1.8) * 4.0

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		queue_free()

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

func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 46
	button.add_theme_stylebox_override("normal", _style(Color("8c693c"), Color("19283b"), 7))
	button.add_theme_stylebox_override("hover", _style(Color("ffdb8c"), Color("29415a"), 7))
	button.add_theme_stylebox_override("pressed", _style(Color("efbc69"), Color("111e30"), 7))
	button.add_theme_stylebox_override("disabled", _style(Color("44414a"), Color("171a20"), 7))
	return button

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
	frame.add_theme_stylebox_override("panel", _style(Color("9d7c4b"), Color("101828"), 12))
	margin.add_child(frame)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	frame.add_child(body)
	var top := HBoxContainer.new()
	body.add_child(top)
	var heading := _label("INVENTORY  ✦  THE VAULT", 25, Color("f5d79c"))
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	var close := _button("CLOSE")
	close.pressed.connect(queue_free)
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
		button.pressed.connect(_set_filter.bind(category))
		_filters.add_child(button)
	var split := HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(split)
	var list_scroll := ScrollContainer.new()
	list_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	split.add_child(list_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 7)
	list_scroll.add_child(_list)
	var detail_scroll := ScrollContainer.new()
	detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	split.add_child(detail_scroll)
	_detail = VBoxContainer.new()
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.add_theme_constant_override("separation", 9)
	detail_scroll.add_child(_detail)
	_status = _label("Select an item to see its details.", 14, Color("b9cee1"))
	body.add_child(_status)

func _set_filter(category: String) -> void:
	_filter = category
	_selected = ""
	_refresh_list()

func _category(id: String) -> String:
	if id.begins_with("larva:"):
		return "LARVAE"
	if id.begins_with("building:"):
		return "BUILDINGS"
	if id.begins_with("decoration:"):
		return "DECORATIONS"
	return "ITEMS"

func _name(id: String) -> String:
	if id.begins_with("larva:"):
		var data: Dictionary = GameManager.mutant_catalog.get(id.trim_prefix("larva:"), {})
		return "%s larva" % str(data.get("name", "Unknown"))
	var dna: Dictionary = DNA.item_data(id)
	if not dna.is_empty():
		return str(dna.get("name", id))
	return id.replace("building:", "").replace("decoration:", "").replace("_", " ").capitalize()

func _icon_for(id: String) -> Texture2D:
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
	var keys: Array = GameManager.inventory.keys()
	keys.sort()
	var shown := 0
	for value in keys:
		var id := str(value)
		var raw: Variant = GameManager.inventory.get(value)
		if not (raw is int or raw is float) or float(raw) <= 0 or not is_finite(float(raw)):
			continue
		if _filter != "ALL" and _category(id) != _filter:
			continue
		shown += 1
		var button := _button("%s   × %d" % [_name(id), int(raw)])
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.icon = _icon_for(id)
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 38)
		button.pressed.connect(_select.bind(id))
		_list.add_child(button)
	if shown == 0:
		_list.add_child(_label("No items in this category yet.", 16, Color("9cabb9")))
	if not _selected.is_empty() and (not GameManager.inventory.has(_selected) or GameManager.get_inventory_count(_selected) <= 0):
		_selected = ""
	_refresh_detail()

func _select(id: String) -> void:
	_selected = id
	_status.text = ""
	_refresh_detail()

func _refresh_detail() -> void:
	_larva_visual = null
	for child in _detail.get_children():
		_detail.remove_child(child)
		child.queue_free()
	if _selected.is_empty():
		_detail.add_child(_label("Choose an item from the vault.", 18, Color("bdcbd8")))
		return
	var id := _selected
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
	elif id in SAFE_ITEMS:
		var use := _button("USE")
		use.pressed.connect(_use_item.bind(id))
		_detail.add_child(use)
	else:
		_detail.add_child(_label("This item has no available action yet."))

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
	card.custom_minimum_size = Vector2(235, 300)
	card.clip_contents = true
	center.add_child(card)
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
		portrait.position = Vector2(25, 15)
		portrait.size = Vector2(185, 210)
		card.add_child(portrait)
	_larva_visual = TextureRect.new()
	_larva_visual.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_larva_visual.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_larva_visual.position = Vector2(62, 145)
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
		missing.position = Vector2(22, 250)
		card.add_child(missing)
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
			var circle := PanelContainer.new()
			circle.tooltip_text = str(gene)
			var circle_style := _style(tint, Color("182337"), 4)
			circle_style.set_corner_radius_all(24)
			circle.add_theme_stylebox_override("panel", circle_style)
			row.add_child(circle)
			var icon := TextureRect.new()
			icon.texture = GeneArt.GLYPHS.get(str(gene))
			icon.custom_minimum_size = Vector2(32, 32)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			circle.add_child(icon)
	_detail.add_child(_label("Owned: %d · Incubates in the larva machine" % GameManager.get_inventory_count("larva:" + identity), 15))
	var place := _button("PLACE IN BREEDER")
	place.pressed.connect(_place_larva.bind(identity))
	_detail.add_child(place)

func _place_larva(identity: String) -> void:
	var machines: Array = []
	for building in GameManager.placed_buildings:
		if is_instance_valid(building) and not building.is_ghost and building.has_method("try_add_larva"):
			machines.append(building)
	if machines.size() != 1:
		_status.text = "A single placed larva machine is required."
		return
	var result: Dictionary = machines[0].call("try_add_larva", identity)
	if result.get("ok", false):
		_status.text = "Larva placed in the larva machine."
		if not result.get("primary_written", false):
			_status.text += " Primary save failed; backup written."
	else:
		_status.text = "Could not place larva: %s" % str(result.get("reason", "unavailable"))

func _use_item(id: String) -> void:
	if id in SAFE_ITEMS and GameManager.get_inventory_count(id) > 0:
		var message: String = GameManager.use_inventory_item(id)
		_status.text = message if not message.is_empty() else "This item cannot be used right now."
