extends Control
## DNA is always applied to the mutant chosen by the caller, never an implicit target.
const Items = preload("res://Scripts/World/BreedDnaItems.gd")
const Rules = preload("res://Scripts/UI/BreederRosterRules.gd")
const BUTTON_ART = preload("res://Assets/UI/Inventory/filter_button.png")
const IDS := ["breed_dna_01", "breed_dna_10", "breed_dna_50", "breed_dna_100"]
var _uid := ""
var _heading: Label
var _status: Label
var _rows: VBoxContainer

func _frame() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("101a2a")
	box.border_color = Color("a27d4d")
	box.set_border_width_all(2)
	box.set_corner_radius_all(12)
	box.set_content_margin_all(14)
	return box

func _skin_button(button: Button) -> void:
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := StyleBoxTexture.new()
		style.texture = BUTTON_ART
		style.set_texture_margin(SIDE_LEFT, 30.0)
		style.set_texture_margin(SIDE_RIGHT, 30.0)
		style.set_texture_margin(SIDE_TOP, 14.0)
		style.set_texture_margin(SIDE_BOTTOM, 14.0)
		style.set_content_margin_all(10)
		if state == "hover":
			style.modulate_color = Color(1.2, 1.1, 0.85)
		elif state == "disabled":
			style.modulate_color = Color(0.5, 0.5, 0.55, 0.65)
		button.add_theme_stylebox_override(state, style)
	button.add_theme_color_override("font_color", Color("f4e3be"))

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.015, 0.035, 0.9)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 20)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _frame())
	margin.add_child(panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	panel.add_child(outer)
	var top := HBoxContainer.new()
	outer.add_child(top)
	_heading = Label.new()
	_heading.text = "ADD BREED DNA"
	_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_heading.add_theme_font_size_override("font_size", 24)
	_heading.add_theme_color_override("font_color", Color("f6d69a"))
	top.add_child(_heading)
	var close := Button.new()
	close.text = "CLOSE"
	_skin_button(close)
	close.custom_minimum_size = Vector2(100, 44)
	close.pressed.connect(queue_free)
	top.add_child(close)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	outer.add_child(_status)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	outer.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 8)
	scroll.add_child(_rows)
	_refresh()

func select_mutant(uid: String) -> void:
	_uid = uid
	if is_node_ready():
		_refresh()

func _target() -> Dictionary:
	var found: Dictionary = {}
	for mutant in GameManager.owned_mutants:
		if mutant is Dictionary and mutant.get("uid", "") == _uid:
			if not found.is_empty():
				return {}
			found = mutant
	return found

func _refresh(message: String = "") -> void:
	if not _rows:
		return
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	var target := _target()
	var dna: int = Rules.dna(target) if not target.is_empty() else -1
	var busy: Dictionary = GameManager.get_breeder_busy_uids()
	var eligible: bool = not _uid.is_empty() and dna >= 0 and dna < 100 and busy.get("ok", false) and _uid not in busy.get("uids", [])
	_heading.text = "ADD BREED DNA · %s" % str(target.get("name", "Mutant"))
	_status.text = message if not message.is_empty() else ("Current DNA: %d%% · Choose an item" % dna if eligible else "This mutant cannot use Breed DNA right now.")
	for id in IDS:
		var info: Dictionary = Items.item_data(id)
		var count: int = GameManager.get_inventory_count(id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		_rows.add_child(row)
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(54, 54)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if ResourceLoader.exists(str(info.get("icon", ""))):
			icon.texture = load(str(info.icon)) as Texture2D
		row.add_child(icon)
		var label := Label.new()
		label.text = "%s   ·   Owned: %d" % [str(info.get("name", id)), count]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(label)
		var use := Button.new()
		use.text = "USE"
		_skin_button(use)
		use.custom_minimum_size = Vector2(90, 48)
		use.disabled = not eligible or count <= 0
		use.pressed.connect(_use_item.bind(id))
		row.add_child(use)

func _use_item(id: String) -> void:
	var result: Dictionary = GameManager.use_breed_dna_item(_uid, id)
	if result.get("ok", false):
		var message := "Breed DNA is now %d%%." % int(result.dna)
		if not result.get("primary_written", false):
			message += " Primary save failed; backup written."
		_refresh(message)
		preload("res://Scripts/UI/VFXOneShot.gd").screen_accent(self, "reward", 1)
	else:
		_refresh("Could not use item: %s" % str(result.get("reason", "unavailable")))

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		queue_free()
