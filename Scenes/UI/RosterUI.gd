extends CanvasLayer
class_name RosterUI

const UIManagerScript = preload("res://UIManager.gd")

var backdrop: ColorRect
var panel: PanelContainer
var list_vbox: VBoxContainer
var detail_title: Label
var detail_rarity_lbl: Label
var detail_stats_lbl: Label
var level_up_btn: Button
var feed_option: OptionButton
var feed_btn: Button
var merge_option: OptionButton
var merge_btn: Button
var feedback_label: Label

var selected_inv_index: int = 0
var _fodder_indices: Array[int] = []
var _triplet_keys: Array[String] = []

const RARITY_COLORS: Dictionary = {
	"Common": Color("b8c4d8"),
	"Rare": Color("47b2ff"),
	"Epic": Color("c56bff"),
	"Legendary": Color("ffae33")
}

func _ready() -> void:
	_build_ui()
	GameManager.mutants_inventory_changed.connect(_on_inventory_changed)
	GameManager.gold_changed.connect(func(_g: int): _refresh_inspector())
	hide_all()

func _build_ui() -> void:
	var ui_theme: Theme = UIManagerScript.create_mobile_theme()

	backdrop = ColorRect.new()
	backdrop.color = Color(0.02, 0.04, 0.10, 0.68)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			close_roster()
	)
	add_child(backdrop)

	panel = PanelContainer.new()
	panel.theme = ui_theme
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -450.0
	panel.offset_right = 450.0
	panel.offset_top = -295.0
	panel.offset_bottom = 295.0
	add_child(panel)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	panel.add_child(root_vbox)

	# Header
	var header := HBoxContainer.new()
	root_vbox.add_child(header)

	var title := Label.new()
	title.text = "Mutant Roster — Level Up, Feed & Merge (3x Tier 1 -> Tier 2)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("ffd86b"))
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(40, 40)
	close_btn.pressed.connect(close_roster)
	header.add_child(close_btn)

	# Split: Left = Scrollable Mutant Roster, Right = Inspector + Level/Feed/Merge
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 16)
	root_vbox.add_child(split)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(390, 0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(scroll)

	list_vbox = VBoxContainer.new()
	list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(list_vbox)

	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 9)
	split.add_child(right_col)

	detail_title = Label.new()
	detail_title.add_theme_font_size_override("font_size", 20)
	detail_title.add_theme_color_override("font_color", Color("ffffff"))
	right_col.add_child(detail_title)

	detail_rarity_lbl = Label.new()
	detail_rarity_lbl.add_theme_font_size_override("font_size", 15)
	right_col.add_child(detail_rarity_lbl)

	detail_stats_lbl = Label.new()
	detail_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_stats_lbl.add_theme_font_size_override("font_size", 14)
	right_col.add_child(detail_stats_lbl)

	level_up_btn = Button.new()
	level_up_btn.custom_minimum_size = Vector2(0, 42)
	level_up_btn.pressed.connect(_on_level_up_pressed)
	right_col.add_child(level_up_btn)

	# Feeding Section
	var feed_hdr := Label.new()
	feed_hdr.text = "FEEDING: Consume Excess Mutant for Massive XP"
	feed_hdr.add_theme_color_override("font_color", Color("8ef5a2"))
	feed_hdr.add_theme_font_size_override("font_size", 14)
	right_col.add_child(feed_hdr)

	var feed_row := HBoxContainer.new()
	feed_row.add_theme_constant_override("separation", 8)
	right_col.add_child(feed_row)

	feed_option = OptionButton.new()
	feed_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feed_row.add_child(feed_option)

	feed_btn = Button.new()
	feed_btn.text = "Feed (+XP)"
	feed_btn.pressed.connect(_on_feed_pressed)
	feed_row.add_child(feed_btn)

	# Sacrifice / Merge Section (3 Identical Tier 1 -> 1 Random Tier 2)
	var merge_hdr := Label.new()
	merge_hdr.text = "SACRIFICE MERGE: 3 Identical Tier 1 -> 1 Random Tier 2"
	merge_hdr.add_theme_color_override("font_color", Color("d59cff"))
	merge_hdr.add_theme_font_size_override("font_size", 14)
	right_col.add_child(merge_hdr)

	var merge_row := HBoxContainer.new()
	merge_row.add_theme_constant_override("separation", 8)
	right_col.add_child(merge_row)

	merge_option = OptionButton.new()
	merge_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	merge_row.add_child(merge_option)

	merge_btn = Button.new()
	merge_btn.text = "Merge 3 -> T2"
	merge_btn.pressed.connect(_on_merge_pressed)
	merge_row.add_child(merge_btn)

	feedback_label = Label.new()
	feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback_label.add_theme_color_override("font_color", Color("ffd86b"))
	feedback_label.add_theme_font_size_override("font_size", 14)
	right_col.add_child(feedback_label)

func open_roster() -> void:
	if AudioManager:
		AudioManager.play_button_click()
	feedback_label.text = ""
	selected_inv_index = clampi(selected_inv_index, 0, maxi(0, GameManager.owned_mutants.size() - 1))
	_rebuild_roster_list()
	backdrop.show()
	panel.show()

func close_roster() -> void:
	if AudioManager and panel.visible:
		AudioManager.play_button_click()
	hide_all()

func hide_all() -> void:
	panel.hide()
	backdrop.hide()

func _on_inventory_changed() -> void:
	if panel.visible:
		selected_inv_index = clampi(selected_inv_index, 0, maxi(0, GameManager.owned_mutants.size() - 1))
		_rebuild_roster_list()

func _rebuild_roster_list() -> void:
	for child in list_vbox.get_children():
		child.queue_free()

	var all_mutants: Array[Dictionary] = GameManager.get_all_owned_mutant_dicts()
	for i in range(all_mutants.size()):
		var m: Dictionary = all_mutants[i]
		var rarity: String = str(m.get("rarity", "Common"))
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = "[Lv.%d | T%d | %s] %s (%s)" % [
			int(m.get("level", 1)),
			int(m.get("tier", 1)),
			rarity,
			str(m.get("name", "Mutant")),
			str(m.get("element", "Pyro"))
		]
		var r_col: Color = RARITY_COLORS.get(rarity, Color.WHITE)
		btn.add_theme_color_override("font_color", r_col.lightened(0.18) if i != selected_inv_index else Color("ffd86b"))
		var idx_capture: int = i
		btn.pressed.connect(func():
			if AudioManager:
				AudioManager.play_button_click()
			selected_inv_index = idx_capture
			_rebuild_roster_list()
		)
		list_vbox.add_child(btn)

	_refresh_inspector()

func _refresh_inspector() -> void:
	if GameManager.owned_mutants.is_empty():
		detail_title.text = "No Mutants Owned"
		return

	selected_inv_index = clampi(selected_inv_index, 0, GameManager.owned_mutants.size() - 1)
	var m: Dictionary = GameManager.owned_mutants[selected_inv_index]
	var rarity: String = str(m.get("rarity", "Common"))
	var lvl: int = int(m.get("level", 1))
	var xp: int = int(m.get("xp", 0))
	var xp_next: int = 100 * lvl

	detail_title.text = "%s  (Lv.%d / 50)" % [str(m.get("name", "Mutant")), lvl]
	detail_rarity_lbl.text = "Rarity: %s  |  Tier %d  |  Element: %s  |  Trait: %s" % [
		rarity,
		int(m.get("tier", 1)),
		str(m.get("element", "Pyro")),
		str(m.get("trait", "Stoic"))
	]
	detail_rarity_lbl.add_theme_color_override("font_color", RARITY_COLORS.get(rarity, Color.WHITE))

	var r_mult: float = CharacterStats.get_rarity_stat_multiplier(rarity)
	detail_stats_lbl.text = "Base HP: %d  |  ATK: %d  |  DEF: %d  |  SPD: %d\nRarity Combat Multiplier: %.2fx  |  XP: %d / %d" % [
		int(m.get("hp", 200)),
		int(m.get("attack", 30)),
		int(m.get("defense", 10)),
		int(m.get("speed", 50)),
		r_mult,
		xp,
		xp_next
	]

	if lvl >= GameManager.MAX_MUTANT_LEVEL:
		level_up_btn.text = "MAX LEVEL (50)"
		level_up_btn.disabled = true
	else:
		var cost: int = GameManager.get_level_up_gold_cost(lvl)
		level_up_btn.text = "Level Up to Lv.%d (%d Gold -> +16 HP, +4 ATK, +2 SPD)" % [lvl + 1, cost]
		level_up_btn.disabled = GameManager.current_gold < cost

	# Populate Feed dropdown
	feed_option.clear()
	_fodder_indices.clear()
	for i in range(GameManager.owned_mutants.size()):
		if i == selected_inv_index:
			continue
		var fm: Dictionary = GameManager.owned_mutants[i]
		feed_option.add_item("%s [Lv.%d %s]" % [
			str(fm.get("name", "Mutant")),
			int(fm.get("level", 1)),
			str(fm.get("rarity", "Common"))
		])
		_fodder_indices.append(i)

	var can_feed: bool = not _fodder_indices.is_empty() and GameManager.owned_mutants.size() > 3 and lvl < GameManager.MAX_MUTANT_LEVEL
	feed_option.disabled = not can_feed
	feed_btn.disabled = not can_feed
	if GameManager.owned_mutants.size() <= 3:
		feed_option.clear()
		feed_option.add_item("Keep min 3 mutants for Arena Squad")

	# Populate Sacrifice Merge dropdown (3 identical Tier 1)
	merge_option.clear()
	_triplet_keys.clear()
	var triplets: Dictionary = GameManager.find_mergeable_triplets()
	for k in triplets.keys():
		var cnt: int = (triplets[k] as Array).size()
		merge_option.add_item("3x %s (Owned: %d)" % [str(k), cnt])
		_triplet_keys.append(str(k))

	if _triplet_keys.is_empty():
		merge_option.add_item("No 3x identical Tier 1 mutants ready")
		merge_option.disabled = true
		merge_btn.disabled = true
	else:
		merge_option.disabled = false
		merge_btn.disabled = false

func _on_level_up_pressed() -> void:
	if GameManager.level_up_mutant_with_gold(selected_inv_index):
		var m: Dictionary = GameManager.owned_mutants[selected_inv_index]
		feedback_label.text = "Leveled up %s to Level %d!" % [str(m.get("name", "")), int(m.get("level", 1))]

func _on_feed_pressed() -> void:
	var sel: int = feed_option.selected
	if sel < 0 or sel >= _fodder_indices.size():
		return
	var fodder_idx: int = _fodder_indices[sel]
	var fodder_name: String = str(GameManager.owned_mutants[fodder_idx].get("name", "Mutant"))
	var target_uid: String = str(GameManager.owned_mutants[selected_inv_index].get("uid", ""))
	var gained: int = GameManager.feed_mutant(selected_inv_index, fodder_idx)

	# Re-find target index after fodder removal
	for i in range(GameManager.owned_mutants.size()):
		if str(GameManager.owned_mutants[i].get("uid", "")) == target_uid:
			selected_inv_index = i
			break

	feedback_label.text = "Fed %s! Gained +%d Level(s)!" % [fodder_name, gained]
	_rebuild_roster_list()

func _on_merge_pressed() -> void:
	var sel: int = merge_option.selected
	if sel < 0 or sel >= _triplet_keys.size():
		return
	var key: String = _triplet_keys[sel]
	var created: Dictionary = GameManager.sacrifice_merge_three_identical(key)
	if not created.is_empty():
		selected_inv_index = GameManager.owned_mutants.size() - 1
		feedback_label.text = "MERGED 3x %s -> Tier 2 [%s] %s!" % [
			key,
			str(created.get("rarity", "Rare")),
			str(created.get("name", "Hybrid"))
		]
		_rebuild_roster_list()

func _unhandled_input(event: InputEvent) -> void:
	if panel and panel.visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close_roster()
		get_viewport().set_input_as_handled()
