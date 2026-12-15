extends Control
## Selection view. A separate controller must revalidate live state and handle
## all transactions; the view never mutates roster, inventory or saved data.
signal parents_changed(first_uid: String, second_uid: String)
signal close_requested()
signal start_requested(first_uid: String, second_uid: String)
signal cancel_requested()
signal collect_requested()

const RosterRules = preload("res://Scripts/UI/BreederRosterRules.gd")
const MutantVisualRegistry = preload("res://Scripts/Mutants/MutantVisuals.gd")
const AmbientFX = preload("res://Scripts/UI/BreederAmbientFX.gd")
const PanelFX = preload("res://Scripts/UI/BreederPanelFX.gd")
const PadFX = preload("res://Scripts/UI/BreederPadFX.gd")
var _roster: Array = []
var _busy: Array = []
var _uids: Array[String] = ["", ""]
var _active_slot := 0
var _counts: Dictionary = {}
# Cache by canonical identity, not UID: repeated roster copies share textures.
var _portraits: Dictionary = {}
var _search: LineEdit
var _gene: OptionButton
var _rarity: OptionButton
var _sort: OptionButton
var _ranges: Dictionary = {}
var _station_art: TextureRect
var _stage: Variant
var _station_level := 1
var _ready_only: CheckBox
var _list: VBoxContainer
var _slots: Array[Button] = []
var _status: Label
var _action: Button
var _cancel: Button
var _mode := "unavailable"
var _job_locked := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_menu()
	_refresh()
	var controller := get_node_or_null("BreederMenuController")
	if controller:
		controller.call_deferred("_refresh")

func selected_uids() -> Array[String]:
	return _uids.duplicate()

## Copy input snapshots so UI filtering and selection cannot mutate the roster.
func set_roster_snapshot(roster: Array, busy_uids: Array) -> void:
	_roster = roster.duplicate(true)
	_busy = busy_uids.duplicate(true)
	_counts = RosterRules.uid_counts(_roster)
	var previous: Array = _uids.duplicate()
	for i in range(2):
		var entry: Dictionary = _find_uid(_uids[i])
		if entry.is_empty() or not RosterRules.eligible(entry, _counts, _busy):
			_uids[i] = ""
	if previous != _uids:
		parents_changed.emit(_uids[0], _uids[1])
	if is_node_ready():
		_refresh()

func _frame(path: String, padding: float = 8.0) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = load("res://Assets/UI/Breeder/" + path) as Texture2D
	box.texture_margin_left = 24.0
	box.texture_margin_right = 24.0
	box.texture_margin_top = 18.0
	box.texture_margin_bottom = 18.0
	box.content_margin_left = padding
	box.content_margin_right = padding
	box.content_margin_top = padding
	box.content_margin_bottom = padding
	return box

func _style_button(button: Button, art: String) -> void:
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box: StyleBoxTexture = _frame(art, 12.0)
		box.modulate_color = Color(0.60, 0.65, 0.65, 0.8) if state == "disabled" else (Color(1.15, 1.15, 1.15) if state == "hover" else Color.WHITE)
		button.add_theme_stylebox_override(state, box)
	button.add_theme_color_override("font_color", Color("d7ffdb"))
	button.add_theme_color_override("font_disabled_color", Color("96a9a4"))

func _style_filter(control: Control) -> void:
	# Compact flat fields preserve text space instead of shrinking a full-width
	# decorative texture into tiny numeric controls.
	for state in ["normal", "hover", "pressed", "focus", "read_only", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("14292d") if state != "focus" else Color("1a393a")
		box.border_color = Color("4d8e89")
		box.set_border_width_all(1)
		box.set_corner_radius_all(3)
		box.content_margin_left = 8
		box.content_margin_right = 8
		box.content_margin_top = 5
		box.content_margin_bottom = 5
		control.add_theme_stylebox_override(state, box)
	control.add_theme_font_size_override("font_size", 14)


func _build_menu() -> void:
	var backdrop := TextureRect.new()
	backdrop.texture = load("res://Assets/UI/Breeder/Background.png") as Texture2D
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var ambient: Control = AmbientFX.new()
	ambient.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(ambient)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 18)
	add_child(margin)
	var menu_scroll := ScrollContainer.new()
	menu_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	menu_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	margin.add_child(menu_scroll)
	var columns := HBoxContainer.new()
	columns.custom_minimum_size = Vector2(980, 650)
	columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 16)
	menu_scroll.add_child(columns)
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_stretch_ratio = 0.95
	frame.add_theme_stylebox_override("panel", _frame("Roster_Panel.png", 38))
	columns.add_child(frame)
	var panel_fx: Control = PanelFX.new()
	panel_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(panel_fx)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	frame.add_child(root)
	var title_frame := PanelContainer.new()
	title_frame.add_theme_stylebox_override("panel", _frame("Header_Plate.png", 8.0))
	root.add_child(title_frame)
	var title := Label.new()
	title.text = "BREEDING CENTER · MUTANT ROSTER"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("aaff92"))
	title_frame.add_child(title)
	_search = LineEdit.new()
	_search.placeholder_text = "Search name or mutant ID"
	_style_filter(_search)
	_search.custom_minimum_size.y = 38
	_search.text_changed.connect(func(_text: String) -> void: _refresh())
	root.add_child(_search)
	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation", 6)
	root.add_child(filters)
	_gene = OptionButton.new()
	_style_filter(_gene)
	_gene.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gene.add_item("All genes")
	for item in RosterRules.GENES:
		_gene.add_item(item)
	_gene.item_selected.connect(func(_index: int) -> void: _refresh())
	filters.add_child(_gene)
	_rarity = OptionButton.new()
	_style_filter(_rarity)
	_rarity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rarity.add_item("All rarities")
	for item in RosterRules.RARITIES:
		_rarity.add_item(item)
	_rarity.item_selected.connect(func(_index: int) -> void: _refresh())
	filters.add_child(_rarity)
	_sort = OptionButton.new()
	_style_filter(_sort)
	_sort.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for label in ["NAME", "LEVEL", "HP", "SPEED", "DNA"]:
		_sort.add_item(label)
	_sort.tooltip_text = "Sort by name or highest stat"
	_sort.item_selected.connect(func(_index: int) -> void: _refresh())
	filters.add_child(_sort)
	var range_grid := GridContainer.new()
	range_grid.columns = 6
	range_grid.add_theme_constant_override("h_separation", 6)
	range_grid.add_theme_constant_override("v_separation", 6)
	root.add_child(range_grid)
	for field in ["level", "hp", "speed", "dna"]:
		var label := Label.new()
		label.text = "DNA %" if field == "dna" else field.to_upper()
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.custom_minimum_size.x = 48
		label.add_theme_font_size_override("font_size", 13)
		range_grid.add_child(label)
		for bound in ["min", "max"]:
			var input := LineEdit.new()
			_style_filter(input)
			input.placeholder_text = bound.to_upper()
			input.custom_minimum_size = Vector2(56, 34)
			input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
			input.text_changed.connect(func(_text: String) -> void: _refresh())
			range_grid.add_child(input)
			_ranges[field + "_" + bound] = input
	_ready_only = CheckBox.new()
	_ready_only.text = "Only ready (100% DNA)"
	_ready_only.toggled.connect(func(_value: bool) -> void: _refresh())
	root.add_child(_ready_only)
	var scroller := ScrollContainer.new()
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroller)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroller.add_child(_list)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 1.25
	right.add_theme_constant_override("separation", 8)
	columns.add_child(right)
	var top := HBoxContainer.new()
	right.add_child(top)
	var caption := Label.new()
	caption.text = "CHOOSE TWO PARENTS"
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.add_theme_font_size_override("font_size", 24)
	top.add_child(caption)
	var close := Button.new()
	close.text = "×"
	close.tooltip_text = "Close breeder"
	close.custom_minimum_size = Vector2(54, 54)
	_style_button(close, "Close_Button.png")
	close.pressed.connect(func() -> void: close_requested.emit())
	top.add_child(close)
	var stage := Control.new()
	stage.set_script(load("res://Scripts/UI/BreederPreviewStage.gd"))
	_stage = stage
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.custom_minimum_size = Vector2(0, 180)
	right.add_child(stage)
	_station_art = TextureRect.new()
	_station_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_station_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_station_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_station_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.add_child(_station_art)
	var pad_fx: Control = PadFX.new()
	pad_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.add_child(pad_fx)
	_stage.set_pad_fx(pad_fx)
	var slot_row := HBoxContainer.new()
	slot_row.add_theme_constant_override("separation", 12)
	right.add_child(slot_row)
	for index in range(2):
		var slot := Button.new()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.custom_minimum_size = Vector2(0, 44)
		slot.clip_text = true
		slot.expand_icon = true
		slot.add_theme_constant_override("icon_max_width", 48)
		_style_button(slot, "Secondary_Button.png")
		slot.pressed.connect(_choose_slot.bind(index))
		slot_row.add_child(slot)
		_slots.append(slot)
	var clear_row := HBoxContainer.new()
	right.add_child(clear_row)
	for index in range(2):
		var clear := Button.new()
		clear.text = "CLEAR PARENT %d" % (index + 1)
		clear.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_button(clear, "Secondary_Button.png")
		clear.pressed.connect(_clear_slot.bind(index))
		clear_row.add_child(clear)
	_status = Label.new()
	_status.text = "Choose two mutants."
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_status)
	var controls := HBoxContainer.new()
	right.add_child(controls)
	_action = Button.new()
	_action.text = "BREEDING NOT AVAILABLE YET"
	_action.disabled = true
	_action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_action.custom_minimum_size = Vector2(0, 60)
	_style_button(_action, "Breed_Button.png")
	_action.add_theme_color_override("font_color", Color("102313"))
	_action.pressed.connect(_on_action)
	controls.add_child(_action)
	_cancel = Button.new()
	_cancel.text = "CANCEL BREEDING"
	_cancel.visible = false
	_style_button(_cancel, "Secondary_Button.png")
	_cancel.pressed.connect(func() -> void: cancel_requested.emit())
	controls.add_child(_cancel)

func play_breeding_accent(style: int, channel: String = "LibraryBreedingAccent") -> void:
	if is_instance_valid(_station_art) and _station_art.get_parent() is Control:
		preload("res://Scripts/UI/VFXOneShot.gd").breeding_stage(_station_art.get_parent() as Control, style, channel)

func set_station_texture(texture: Texture2D, level: int = 1) -> void:
	_station_level = clampi(level, 1, 3)
	if _station_art:
		_station_art.texture = texture
	if _stage:
		_stage.set_art(texture, _station_level)


## Controller-facing view state. Set explicit active parents only after a fresh
## roster snapshot, so the normal busy filter cannot erase displayed parents.
func set_active_parents(ids: Array) -> void:
	_job_locked = ids.size() == 2
	if _job_locked and ids[0] is String and ids[1] is String:
		_uids[0] = ids[0]
		_uids[1] = ids[1]
	elif not _job_locked:
		_uids[0] = ""
		_uids[1] = ""
	if is_node_ready():
		_refresh()

func set_operation(mode: String, message: String, enabled: bool, allow_cancel: bool) -> void:
	_mode = mode
	if _stage:
		_stage.set_job_active(mode == "waiting")
	if not is_node_ready():
		return
	_status.text = message
	_action.disabled = not enabled
	_action.text = {"start": "START BREEDING", "collect": "COLLECT LARVA", "waiting": "BREEDING..."}.get(mode, "BREEDING UNAVAILABLE")
	_cancel.visible = allow_cancel
	_cancel.disabled = not allow_cancel

func _on_action() -> void:
	if _mode == "start":
		start_requested.emit(_uids[0], _uids[1])
	elif _mode == "collect":
		collect_requested.emit()

func _find_uid(uid: String) -> Dictionary:
	if uid.is_empty() or int(_counts.get(uid, 0)) != 1:
		return {}
	for mutant in _roster:
		if mutant is Dictionary and mutant.get("uid") == uid:
			return mutant
	return {}

# Unknown or unavailable identities intentionally have no portrait; never
# substitute another named mutant's artwork. Their text remains selectable.
func _portrait_for(mutant: Dictionary) -> Texture2D:
	if mutant.is_empty():
		return null
	var identity: String = str(mutant.get("template_id", mutant.get("id", "")))
	var prefix: String = MutantVisualRegistry.resolve(identity, str(mutant.get("sheet_prefix", "")), str(mutant.get("name", "")))
	if prefix == "Unrigged" or not MutantVisualRegistry.ENTRIES.has(prefix):
		return null
	if _portraits.has(prefix):
		return _portraits[prefix] as Texture2D
	var definition: Dictionary = MutantVisualRegistry.ENTRIES[prefix]
	var path: String = MutantVisualRegistry.ROOT + str(definition["folder"]) + str(definition["master"])
	if not ResourceLoader.exists(path):
		return null
	var portrait: Texture2D = MutantVisualRegistry.portrait(prefix)
	_portraits[prefix] = portrait
	return portrait

func _choose_slot(index: int) -> void:
	if _job_locked:
		return
	_active_slot = index
	_refresh()

func _clear_slot(index: int) -> void:
	if _job_locked:
		return
	_uids[index] = ""
	_active_slot = index
	parents_changed.emit(_uids[0], _uids[1])
	_refresh()

func _pick(uid: String) -> void:
	if _job_locked:
		return
	var mutant := _find_uid(uid)
	if mutant.is_empty() or not RosterRules.eligible(mutant, _counts, _busy) or uid == _uids[1 - _active_slot]:
		return
	_uids[_active_slot] = uid
	if _uids[1 - _active_slot].is_empty():
		_active_slot = 1 - _active_slot
	parents_changed.emit(_uids[0], _uids[1])
	_refresh()

func _open_dna(uid: String) -> void:
	if has_node("BreedDnaInventory"):
		return
	var panel := Control.new()
	panel.name = "BreedDnaInventory"
	panel.set_script(load("res://Scripts/UI/MutantDnaMenu.gd"))
	add_child(panel)
	panel.call("select_mutant", uid)

func _range_values() -> Dictionary:
	var result := {}
	for key in _ranges:
		var input: LineEdit = _ranges[key]
		result[key] = input.text
	return result

func _sort_entries(a: Dictionary, b: Dictionary) -> bool:
	var mode: String = _sort.text if _sort else "NAME"
	if mode != "NAME":
		var av: float = RosterRules.sort_value(a, mode)
		var bv: float = RosterRules.sort_value(b, mode)
		if av != bv:
			return av > bv
	var an: String = str(a.get("name", "")).to_lower()
	var bn: String = str(b.get("name", "")).to_lower()
	if an != bn:
		return an < bn
	return str(a.get("uid", "")) < str(b.get("uid", ""))

func _refresh() -> void:
	if not _list:
		return
	if _stage:
		_stage.set_parents([_find_uid(_uids[0]), _find_uid(_uids[1])])
	for index in range(2):
		var mutant := _find_uid(_uids[index])
		var name_text: String = str(mutant.get("name", "Choose mutant")) if not mutant.is_empty() else "Choose mutant"
		_slots[index].text = "%s PARENT %d · %s" % ["▶" if _active_slot == index else "", index + 1, name_text]
		_slots[index].icon = _portrait_for(mutant)
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var shown := 0
	var candidates: Array[Dictionary] = []
	var ranges: Dictionary = _range_values()
	for candidate in _roster:
		if candidate is Dictionary and RosterRules.matches(candidate, _search.text, _gene.text, _rarity.text, _ready_only.button_pressed, _counts, _busy) and RosterRules.matches_ranges(candidate, ranges):
			candidates.append(candidate)
	candidates.sort_custom(_sort_entries)
	for item in candidates:
		var uid: String = str(item.get("uid", ""))
		var value: int = RosterRules.dna(item)
		var genes: Variant = item.get("genes", [])
		var gene_names := PackedStringArray()
		if genes is Array:
			for gene_value in genes:
				if gene_value is String:
					gene_names.append(gene_value)
		var gene_text: String = ", ".join(gene_names) if not gene_names.is_empty() else "Unknown genes"
		var ready: bool = RosterRules.eligible(item, _counts, _busy)
		var card := Button.new()
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.custom_minimum_size = Vector2(0, 90)
		card.clip_text = true
		card.add_theme_font_size_override("font_size", 14)
		_style_button(card, "Mutant_Card.png")
		card.expand_icon = true
		card.add_theme_constant_override("icon_max_width", 56)
		card.icon = _portrait_for(item)
		card.text = "%s  ·  %s  ·  Lv.%s\n%s  ·  DNA %s%%  ·  %s" % [str(item.get("name", "Mutant")), str(item.get("rarity", "Unknown")), str(item.get("level", 1)), gene_text, str(value) if value >= 0 else "?", "READY" if ready else "UNAVAILABLE"]
		card.tooltip_text = "UID: " + uid
		card.disabled = _job_locked or not ready or uid == _uids[1 - _active_slot]
		card.pressed.connect(_pick.bind(uid))
		var dna_bar := ProgressBar.new()
		dna_bar.show_percentage = false
		dna_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dna_bar.min_value = 0
		dna_bar.max_value = 100
		dna_bar.value = maxi(value, 0)
		dna_bar.anchor_left = 0.22
		dna_bar.anchor_right = 0.95
		dna_bar.anchor_top = 1.0
		dna_bar.anchor_bottom = 1.0
		dna_bar.offset_top = -16
		dna_bar.offset_bottom = -7
		dna_bar.add_theme_stylebox_override("background", _frame("Dna_Bar.png", 0.0))
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color("8ce737")
		dna_bar.add_theme_stylebox_override("fill", fill)
		card.add_child(dna_bar)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		_list.add_child(row)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(card)
		var refill := Button.new()
		refill.text = "+ DNA"
		refill.tooltip_text = "Use a Breed DNA item on this mutant"
		refill.custom_minimum_size = Vector2(70, 0)
		refill.disabled = _job_locked or uid.is_empty() or int(_counts.get(uid, 0)) != 1 or uid in _busy or value < 0 or value >= 100
		_style_button(refill, "Secondary_Button.png")
		refill.pressed.connect(_open_dna.bind(uid))
		row.add_child(refill)
		shown += 1
	if shown == 0:
		var empty := Label.new()
		empty.text = "No mutants match these filters."
		_list.add_child(empty)
