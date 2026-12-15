extends CanvasLayer
class_name SquadSelectUI
## Native pre-battle menu. Reference-inspired hierarchy, Nemsis-owned data/art.
## Draft edits are local until Start; Cancel never changes the committed squad.
signal confirmed(squad: Array[Dictionary])
signal cancelled

const Art = preload("res://Scripts/UI/CollectionSkin.gd")
const UI = preload("res://UIManager.gd")
const GeneButton = preload("res://Scripts/UI/SquadGeneButton.gd")
const REFERENCE_SKIN := "res://Assets/UI/ReferenceSkin/"
const PAGE_SIZE: int = 12
const SQUAD_ART: String = "res://Assets/UI/Squad/"
const CYAN := Color("7fe6f2")
const GOLD := Color("f4ce84")
const TEXT := Color("e0eaf3")
const MUTED := Color("91a8bc")
const COLORS: Dictionary = {"Common":Color("98a9b7"), "Rare":Color("68c6dc"), "Epic":Color("b893ef"), "Legendary":Color("f1c76e")}
const GENE_COLORS: Dictionary = {"Pyro":Color("f49b77"), "Aqua":Color("78cbef"), "Terra":Color("a0cf88"), "Aether":Color("b4e9f3"), "Umbra":Color("b095db"), "Mecha":Color("80d6ce"), "Prism":Color("d3a7f2")}

## Campaign selects 1–3 available owned fighters, without arena loaners.
## Set before the scene enters the tree; ordinary Arena keeps its existing rules.
var campaign_mode := false
var _campaign_busy_unavailable := false
var draft: Array[String] = []
var owned: Array[Dictionary] = []
var filtered: Array[Dictionary] = []
var page: int = 0
var gene: String = ""
var rarity: String = ""
var attack_type: String = ""
var sort_by: String = "Level"
var _leaving: bool = false
var _syncing: bool = false
var _root: Control
var _margin: MarginContainer
var _body: VBoxContainer
var _scroll: ScrollContainer
var _slots: GridContainer
var _grid: GridContainer
var _selection_title: Label
var _totals: Label
var _count: Label
var _results: Label
var _empty: Label
var _title: Label
var _subtitle: Label
var _currency: Label
var _pages: HBoxContainer
var _page_label: Label
var _gene_buttons: Dictionary = {}
var _column: VBoxContainer
var _selected_panel: PanelContainer
var _filter_panel: PanelContainer
var _selected_body: BoxContainer
var _filter_column: VBoxContainer
var _gene_row: HFlowContainer
var _roster_heading: BoxContainer
var _footer: BoxContainer
var start_button: Button
var auto_button: Button
var back_button: Button
var previous_button: Button
var next_button: Button
var search_input: LineEdit
var rarity_filter: OptionButton
var type_filter: OptionButton
var sort_picker: OptionButton

func _ready() -> void:
	layer = 30
	var all_owned: Array[Dictionary] = GameManager.get_all_owned_mutant_dicts()
	draft = ArenaSquad.selected(all_owned)
	_update_owned(all_owned)
	if campaign_mode:
		var available_draft: Array[String] = []
		for mutant in ArenaSquad.resolve(draft, owned):
			available_draft.append(str(mutant.uid))
		draft = available_draft
	_build()
	_relayout()
	_refresh()
	get_viewport().size_changed.connect(_relayout)
	GameManager.mutants_inventory_changed.connect(_inventory_changed)
	GameManager.gold_changed.connect(func(_value: int) -> void: _update_currency())
	GameManager.gems_changed.connect(func(_value: int) -> void: _update_currency())
	back_button.grab_focus()

func _plate(padding: float = 16, border: Color = Color("35516b"), fill: Color = Color("112338")) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style

func _art_panel(padding: float, bronze: bool = false) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = load(REFERENCE_SKIN + ("Panel_Bronze.png" if bronze else "Panel_Navy.png")) as Texture2D
	style.texture_margin_left = 14
	style.texture_margin_right = 14
	style.texture_margin_top = 14
	style.texture_margin_bottom = 14
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style

func _label(text: String, size: int = 16, color: Color = TEXT) -> Label:
	return Art.label(text, size, color, true)

func _button(text: String, action: Callable, gold: bool = false, frame: String = "Blue") -> Button:
	var button: Button = Art.button(text, gold)
	button.custom_minimum_size = Vector2(0, 44)
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(action)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxTexture.new()
		style.texture = load(REFERENCE_SKIN + ("Button_Gold.png" if gold else "Button_" + frame + ".png")) as Texture2D
		style.texture_margin_left = 16
		style.texture_margin_right = 16
		style.texture_margin_top = 14
		style.texture_margin_bottom = 14
		style.content_margin_left = 14
		style.content_margin_right = 14
		style.content_margin_top = 6
		style.content_margin_bottom = 6
		style.modulate_color = {"hover":Color(1.15,1.15,1.15), "pressed":Color(0.78,0.82,0.86), "focus":Color(1.15,1.15,1.15), "disabled":Color(0.42,0.47,0.52)}.get(state, Color.WHITE)
		button.add_theme_stylebox_override(state, style)
	button.add_theme_color_override("font_color", Color("fff0c9") if gold else TEXT)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color("fff0c9") if gold else TEXT)
	button.add_theme_color_override("font_focus_color", Color("fff0c9") if gold else TEXT)
	button.add_theme_constant_override("outline_size", 2)
	button.add_theme_color_override("font_outline_color", Color("23170d"))
	return button

func _build() -> void:
	_root = Control.new()
	_root.name = "SquadScreen"
	_root.theme = UI.create_mobile_theme()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var background: TextureRect = Art.image(SQUAD_ART + "Squad_Backdrop.png")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.modulate = Color.WHITE
	_root.add_child(background)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.025, 0.05, 0.085, 0.16)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(shade)
	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	_column = column
	_margin.add_child(column)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	column.add_child(header)
	back_button = _button("‹ BACK", _cancel, false, "Bronze")
	back_button.name = "BackButton"
	back_button.custom_minimum_size.x = 88
	header.add_child(back_button)
	var identity := VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_theme_constant_override("separation", 0)
	header.add_child(identity)
	_title = _label("SELECT SQUAD", 26)
	identity.add_child(_title)
	_subtitle = _label("ARENA I  /  SELECT 1–3 MUTANTS" if campaign_mode else "NEON COLOSSEUM  /  3v3 ARENA", 11, MUTED)
	identity.add_child(_subtitle)
	_currency = _label("", 15, GOLD)
	_currency.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(_currency)
	_update_currency()

	_scroll = ScrollContainer.new()
	_scroll.name = "SquadContentScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 12)
	_scroll.add_child(_body)
	var selected_panel := PanelContainer.new()
	_selected_panel = selected_panel
	selected_panel.add_theme_stylebox_override("panel", _art_panel(8))
	_body.add_child(selected_panel)
	var selected_body := BoxContainer.new()
	_selected_body = selected_body
	selected_body.add_theme_constant_override("separation", 10)
	selected_panel.add_child(selected_body)
	var selected_heading := VBoxContainer.new()
	selected_heading.custom_minimum_size.x = 118
	selected_heading.add_theme_constant_override("separation", 4)
	selected_body.add_child(selected_heading)
	_selection_title = _label("SELECTED SQUAD  0 / 3", 17)
	_selection_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_selection_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	selected_heading.add_child(_selection_title)
	var clear_button: Button = _button("CLEAR", _clear_draft, false, "Bronze")
	clear_button.custom_minimum_size.x = 84
	selected_heading.add_child(clear_button)
	_slots = GridContainer.new()
	_slots.name = "SelectedSlots"
	_slots.columns = 3
	_slots.add_theme_constant_override("h_separation", 14)
	_slots.add_theme_constant_override("v_separation", 12)
	selected_body.add_child(_slots)
	_totals = _label("", 12, CYAN)
	_totals.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_totals.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	selected_heading.add_child(_totals)

	_roster_heading = BoxContainer.new()
	_roster_heading.add_theme_constant_override("separation", 12)
	_roster_heading.add_child(_label("MUTANT ROSTER", 18))
	_results = _label("", 12, MUTED)
	_results.size_flags_horizontal = Control.SIZE_SHRINK_END
	_results.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_results.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_roster_heading.add_child(_results)
	var filter_panel := PanelContainer.new()
	_filter_panel = filter_panel
	filter_panel.add_theme_stylebox_override("panel", _art_panel(8))
	_body.add_child(filter_panel)
	var filter_column := VBoxContainer.new()
	_filter_column = filter_column
	filter_column.add_theme_constant_override("separation", 6)
	filter_panel.add_child(filter_column)
	filter_column.add_child(_roster_heading)
	var gene_row := HFlowContainer.new()
	_gene_row = gene_row
	gene_row.add_theme_constant_override("h_separation", 6)
	gene_row.add_theme_constant_override("v_separation", 6)
	gene_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter_column.add_child(gene_row)
	_roster_heading.move_child(_results, _roster_heading.get_child_count() - 1)
	var gene_options: Array[String] = [""]
	gene_options.append_array(ArenaSquad.GENES)
	for key in gene_options:
		var chip: Button = GeneButton.new()
		chip.configure(key, GENE_COLORS.get(key, GOLD))
		chip.pressed.connect(_set_gene.bind(key))
		chip.tooltip_text = "Any owned mutant" if key.is_empty() else "Has the %s gene (primary or secondary)" % key
		gene_row.add_child(chip)
		_gene_buttons[key] = chip
	var filters := HFlowContainer.new()
	filters.add_theme_constant_override("h_separation", 10)
	filters.add_theme_constant_override("v_separation", 8)
	filter_column.add_child(filters)
	search_input = LineEdit.new()
	search_input.name = "SearchOwnedMutants"
	search_input.add_theme_stylebox_override("normal", _plate(12, Color("73634e"), Color("101c2a")))
	search_input.add_theme_stylebox_override("focus", _plate(12, GOLD, Color("152738")))
	search_input.placeholder_text = "Search owned mutants…"
	search_input.custom_minimum_size = Vector2(210, 44)
	search_input.clear_button_enabled = true
	search_input.text_changed.connect(func(_text: String) -> void: _filter_changed())
	filters.add_child(search_input)
	type_filter = _option(filters, ["ALL ATTACK TYPES", "Melee", "Ranged"], 160)
	type_filter.name = "AttackTypeFilter"
	type_filter.item_selected.connect(func(index: int) -> void:
		attack_type = "" if index == 0 else type_filter.get_item_text(index)
		_filter_changed()
	)
	var rarity_options: Array[String] = ["ALL RARITIES"]
	rarity_options.append_array(ArenaSquad.RARITIES)
	rarity_filter = _option(filters, rarity_options, 154)
	rarity_filter.name = "RarityFilter"
	rarity_filter.item_selected.connect(func(index: int) -> void:
		rarity = "" if index == 0 else rarity_filter.get_item_text(index)
		_filter_changed()
	)
	var sort_options: Array[String] = []
	for key in ArenaSquad.SORTS: sort_options.append("SORT: " + key.to_upper() + (" A–Z" if key == "Name" else " ↓"))
	sort_picker = _option(filters, sort_options, 164)
	sort_picker.name = "SortOwnedMutants"
	sort_picker.item_selected.connect(func(index: int) -> void:
		sort_by = ArenaSquad.SORTS[index]
		_filter_changed()
	)
	var reset: Button = _button("RESET FILTERS", _reset_filters, false, "Bronze")
	reset.custom_minimum_size.x = 132
	reset.add_theme_font_size_override("font_size", 12)
	filters.add_child(reset)
	_empty = _label("", 16, MUTED)
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(_empty)
	_grid = GridContainer.new()
	_grid.name = "OwnedMutantGrid"
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 14)
	_body.add_child(_grid)
	var pages := HBoxContainer.new()
	_pages = pages
	pages.alignment = BoxContainer.ALIGNMENT_CENTER
	pages.add_theme_constant_override("separation", 12)
	_body.add_child(pages)
	previous_button = _button("‹ PREVIOUS", _turn_page.bind(-1))
	previous_button.custom_minimum_size.x = 120
	pages.add_child(previous_button)
	_page_label = _label("", 13, MUTED)
	_page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pages.add_child(_page_label)
	next_button = _button("NEXT ›", _turn_page.bind(1))
	next_button.custom_minimum_size.x = 120
	pages.add_child(next_button)

	var footer_panel := PanelContainer.new()
	footer_panel.add_theme_stylebox_override("panel", _art_panel(8))
	column.add_child(footer_panel)
	_footer = BoxContainer.new()
	_footer.add_theme_constant_override("separation", 16)
	footer_panel.add_child(_footer)
	_count = _label("", 13, MUTED)
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_count.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_footer.add_child(_count)
	var footer_actions := HBoxContainer.new()
	footer_actions.add_theme_constant_override("separation", 10)
	_footer.add_child(footer_actions)
	auto_button = _button("AUTO-FILL", _auto_fill)
	auto_button.name = "AutoFillButton"
	auto_button.custom_minimum_size.x = 116
	auto_button.tooltip_text = "Keep your picks; fill empty slots from all owned mutants, highest level first."
	footer_actions.add_child(auto_button)
	start_button = _button("START BATTLE", _start, true)
	start_button.name = "StartBattleButton"
	start_button.custom_minimum_size = Vector2(176, 52)
	start_button.tooltip_text = "Fight with these three owned instances. No entry cost is added."
	footer_actions.add_child(start_button)

func _option(parent: Control, entries: Array[String], width: float) -> OptionButton:
	var option := OptionButton.new()
	option.custom_minimum_size = Vector2(width, 44)
	option.fit_to_longest_item = false
	for state in ["normal", "hover", "pressed", "focus"]:
		option.add_theme_stylebox_override(state, _plate(12, GOLD.darkened(0.5) if state == "normal" else GOLD, Color("152535")))
	option.clip_text = true
	option.add_theme_font_size_override("font_size", 13)
	for entry in entries: option.add_item(entry)
	parent.add_child(option)
	return option

func _clear_children(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func _refresh() -> void:
	_rebuild_slots()
	_rebuild_grid()
	var eligible: int = ArenaSquad.query(owned).size()
	var required: int = mini(ArenaSquad.CAPACITY, eligible)
	_count.text = "SELECTED  %d / 3     •     AVAILABLE  %d\nFormation order: Vanguard → Center → Flank" % [draft.size(), eligible]
	if campaign_mode:
		start_button.disabled = draft.is_empty() or _leaving or _campaign_busy_unavailable
		start_button.text = "START CAMPAIGN BATTLE" if not draft.is_empty() else "CHOOSE AT LEAST ONE"
	else:
		start_button.disabled = draft.size() != required or _leaving
		start_button.text = ("START BATTLE • LOANERS FILL EMPTY" if required < 3 else "START BATTLE") if draft.size() == required else "CHOOSE %d MORE" % (required - draft.size())
	auto_button.disabled = draft.size() >= required or _campaign_busy_unavailable

func _rebuild_slots() -> void:
	_clear_children(_slots)
	var chosen: Array[Dictionary] = ArenaSquad.resolve(draft, owned)
	var total_hp: int = 0
	var total_attack: int = 0
	for index in range(3):
		var panel := PanelContainer.new()
		panel.name = "FormationSlot%d" % index
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.custom_minimum_size.y = 96
		var mutant: Dictionary = chosen[index] if index < chosen.size() else {}
		var accent: Color = COLORS.get(str(mutant.get("rarity", "")), Color("415d73"))
		panel.add_theme_stylebox_override("panel", _art_panel(8, str(mutant.get("rarity", "")) == "Legendary"))
		_slots.add_child(panel)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 7)
		panel.add_child(column)
		column.add_child(_label("0%d  /  %s" % [index + 1, ["VANGUARD", "CENTER", "FLANK"][index]], 11, CYAN))
		if mutant.is_empty():
			var empty := _label("+   SELECT A MUTANT", 15, MUTED)
			empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
			column.add_child(empty)
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		column.add_child(row)
		var portrait: TextureRect = _portrait(mutant)
		portrait.custom_minimum_size = Vector2(56, 60)
		row.add_child(portrait)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 4)
		row.add_child(info)
		info.add_child(_label(str(mutant.get("rarity", "Common")).to_upper(), 10, accent))
		var title: Label = _label(str(mutant.get("name", "Mutant")), 15)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(title)
		info.add_child(_label("Lv.%d  •  %s" % [int(mutant.get("level", 1)), str(mutant.get("attack_type", "Melee"))], 11, MUTED))
		var remove: Button = _button("REMOVE", _toggle.bind(str(mutant["uid"])), false, "Red")
		remove.add_theme_font_size_override("font_size", 11)
		remove.size_flags_horizontal = Control.SIZE_SHRINK_END
		remove.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(remove)
		total_hp += int(mutant.get("hp", 0))
		total_attack += int(mutant.get("attack", 0))
	_selection_title.text = "SQUAD  %d / 3" % draft.size()
	_totals.text = "HP %d  /  ATK %d" % [total_hp, total_attack]
	_totals.tooltip_text = "Base squad totals. Existing rarity, traits and formation modifiers apply in battle."

func _portrait(mutant: Dictionary) -> TextureRect:
	var portrait := TextureRect.new()
	portrait.texture = MutantVisuals.portrait_for_data(mutant)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return portrait

func _rebuild_grid() -> void:
	_clear_children(_grid)
	filtered = ArenaSquad.query(owned, gene, rarity, attack_type, sort_by, search_input.text)
	var page_count: int = maxi(1, ceili(float(filtered.size()) / PAGE_SIZE))
	page = clampi(page, 0, page_count - 1)
	for index in range(page * PAGE_SIZE, mini((page + 1) * PAGE_SIZE, filtered.size())):
		var mutant: Dictionary = filtered[index]
		var uid: String = str(mutant["uid"])
		var selected_index: int = draft.find(uid)
		var accent: Color = COLORS.get(str(mutant.get("rarity", "Common")), MUTED)
		var card := Button.new()
		card.name = "Owned_" + uid.validate_node_name()
		card.custom_minimum_size = Vector2(0, 208)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.clip_contents = true
		card.tooltip_text = "%s • %s\nHP %d / ATK %d / DEF %d / SPD %d\n%s" % [str(mutant.get("name", "Mutant")), " + ".join(ArenaSquad.genes(mutant)), int(mutant.get("hp",0)), int(mutant.get("attack",0)), int(mutant.get("defense",0)), int(mutant.get("speed",0)), "Remove from squad" if selected_index >= 0 else "Add this owned instance to squad"]
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			var color: Color = CYAN if selected_index >= 0 or state in ["hover", "focus"] else accent.darkened(0.25)
			var style: StyleBoxFlat = _plate(10, color, Color("152e43") if selected_index >= 0 else Color("102135"))
			style.set_border_width_all(2 if selected_index >= 0 or state == "focus" else 1)
			if state == "normal" and selected_index < 0:
				card.add_theme_stylebox_override(state, _art_panel(10, str(mutant.get("rarity", "")) == "Legendary"))
			else:
				card.add_theme_stylebox_override(state, style)
		card.pressed.connect(_toggle.bind(uid))
		_grid.add_child(card)
		var margin := MarginContainer.new()
		margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for side in ["left", "right", "top", "bottom"]: margin.add_theme_constant_override("margin_" + side, 10)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(margin)
		var info := VBoxContainer.new()
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_theme_constant_override("separation", 5)
		margin.add_child(info)
		info.add_child(_label(str(mutant.get("rarity", "Common")).to_upper(), 10, accent))
		var portrait: TextureRect = _portrait(mutant)
		portrait.custom_minimum_size.y = 76
		portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
		info.add_child(portrait)
		var title: Label = _label(str(mutant.get("name", "Mutant")), 14)
		title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		info.add_child(title)
		var gene_names: PackedStringArray = PackedStringArray(ArenaSquad.genes(mutant))
		var genes_label: Label = _label(" + ".join(gene_names), 11, GENE_COLORS.get(gene_names[0] if not gene_names.is_empty() else "", MUTED))
		genes_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		info.add_child(genes_label)
		info.add_child(_label("Lv.%d  •  HP %d" % [int(mutant.get("level",1)), int(mutant.get("hp",0))], 12))
		var status: String = "SQUAD %d  •  TAP TO REMOVE" % (selected_index + 1) if selected_index >= 0 else str(mutant.get("attack_type", "Melee")).to_upper() + "  •  + ADD"
		var status_label: Label = _label(status, 10, CYAN if selected_index >= 0 else MUTED)
		status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		info.add_child(status_label)
		if MutantVisuals.for_data(mutant)["prefix"] == "Unrigged":
			card.tooltip_text += "\nIndividual art is not rigged yet; this is the neutral silhouette."
			info.add_child(_label("ART PENDING", 10, MUTED))
	_results.text = "%d MATCHES  /  %d OWNED" % [filtered.size(), owned.size()]
	_empty.visible = filtered.is_empty()
	if campaign_mode and _campaign_busy_unavailable:
		_empty.text = "Breeding status is unavailable. Campaign selection is disabled to protect busy mutants."
	elif campaign_mode and owned.is_empty():
		_empty.text = "No available mutants. Breeding mutants cannot join the campaign."
	else:
		_empty.text = "No owned mutants match these filters. Try RESET FILTERS." if not owned.is_empty() else "No owned mutants available. Acquire mutants through the existing game first."
	_page_label.text = "%d / %d" % [page + 1, page_count]
	previous_button.disabled = page == 0
	next_button.disabled = page + 1 >= page_count
	for key in _gene_buttons: (_gene_buttons[key] as Button).set_pressed_no_signal(key == gene)

func _toggle(uid: String) -> void:
	if _leaving: return
	var was_selected: bool = draft.has(uid)
	if was_selected: draft.erase(uid)
	elif draft.size() < 3:
		var query: Array[String] = [uid]
		if not ArenaSquad.resolve(query, owned).is_empty(): draft.append(uid)
	_refresh()
	var card: Control = _grid.get_node_or_null("Owned_" + uid.validate_node_name()) as Control
	if card != null:
		card.grab_focus()
		if not was_selected and draft.has(uid):
			preload("res://Scripts/UI/VFXOneShot.gd").button_accent(card as Button, "selection", 2)

func _clear_draft() -> void:
	draft.clear()
	_refresh()

func _auto_fill() -> void:
	draft = ArenaSquad.auto_fill(draft, owned)
	_refresh()

func _set_gene(value: String) -> void:
	gene = value
	_filter_changed()

func _filter_changed() -> void:
	if _syncing: return
	page = 0
	_rebuild_grid()

func _reset_filters() -> void:
	_syncing = true
	gene = ""
	rarity = ""
	attack_type = ""
	sort_by = "Level"
	search_input.text = ""
	type_filter.select(0)
	rarity_filter.select(0)
	sort_picker.select(0)
	_syncing = false
	_filter_changed()

func _turn_page(direction: int) -> void:
	page += direction
	_rebuild_grid()
	# Bring the roster heading back into view without moving anchored controls.
	_scroll.ensure_control_visible(_grid)

func _update_owned(all_owned: Array[Dictionary]) -> void:
	_campaign_busy_unavailable = false
	owned = all_owned
	if not campaign_mode:
		return
	var busy: Dictionary = GameManager.get_breeder_busy_uids()
	_campaign_busy_unavailable = not busy.get("ok", false) or not busy.get("uids") is Array
	owned = []
	if _campaign_busy_unavailable:
		return
	for mutant in all_owned:
		if str(mutant.get("uid", "")) not in busy.uids:
			owned.append(mutant)

func _inventory_changed() -> void:
	_update_owned(GameManager.get_all_owned_mutant_dicts())
	var valid: Array[String] = []
	for mutant in ArenaSquad.resolve(draft, owned): valid.append(str(mutant["uid"]))
	draft = valid
	_refresh()

func _update_currency() -> void:
	_currency.text = "GOLD  %d     GEMS  %d" % [GameManager.current_gold, GameManager.premium_gems]

func _start() -> void:
	if _leaving: return
	_inventory_changed()
	if campaign_mode:
		if _campaign_busy_unavailable or draft.is_empty() or draft.size() > ArenaSquad.CAPACITY or ArenaSquad.resolve(draft, owned).size() != draft.size():
			return
	elif not ArenaSquad.confirm(draft, owned):
		return
	_leaving = true
	start_button.disabled = true
	confirmed.emit(ArenaSquad.resolve(draft, owned))
	queue_free()

func _cancel() -> void:
	if _leaving: return
	_leaving = true
	cancelled.emit()
	queue_free()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cancel()

func _relayout() -> void:
	var viewport: Vector2 = get_viewport().get_visible_rect().size
	var edge: int = 12
	for side in ["left", "right", "top", "bottom"]: _margin.add_theme_constant_override("margin_" + side, edge)
	_title.add_theme_font_size_override("font_size", 20 if viewport.x < 700 else 26)
	_subtitle.visible = viewport.x >= 420
	_results.visible = viewport.x >= 1200
	_currency.visible = viewport.x >= 760
	auto_button.custom_minimum_size.x = 96 if viewport.x < 400 else 116
	start_button.custom_minimum_size.x = 148 if viewport.x < 400 else 176
	for button in [previous_button, next_button]:
		button.custom_minimum_size.x = 90 if viewport.x < 400 else 120
		button.add_theme_font_size_override("font_size", 12 if viewport.x < 400 else 15)
	var desktop: bool = viewport.x >= 1000 and viewport.y >= 640
	_selected_body.vertical = not desktop
	_slots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slots.columns = 3 if desktop else 1
	_selection_title.add_theme_font_size_override("font_size", 14)
	# Desktop: fixed formation/filters and independently scrolling roster, as
	# in the reference. Short/mobile: scroll the whole body to preserve targets.
	var panel_parent: Node = _column if desktop else _body
	for panel in [_selected_panel, _filter_panel]:
		if panel.get_parent() != panel_parent: panel.reparent(panel_parent, false)
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_parent.move_child(_selected_panel, 1 if desktop else 0)
	panel_parent.move_child(_filter_panel, 2 if desktop else 1)
	var gene_parent: Node = _roster_heading if desktop else _filter_column
	if _gene_row.get_parent() != gene_parent: _gene_row.reparent(gene_parent, false)
	gene_parent.move_child(_gene_row, 1)
	for chip in _gene_buttons.values(): chip.set_compact(desktop)
	_roster_heading.vertical = false
	var pager_parent: Node = _footer if desktop else _body
	if _pages.get_parent() != pager_parent: _pages.reparent(pager_parent, false)
	pager_parent.move_child(_pages, 1 if desktop else pager_parent.get_child_count() - 1)
	_pages.size_flags_vertical = Control.SIZE_SHRINK_CENTER if desktop else Control.SIZE_FILL

	_grid.columns = maxi(1, mini(6, int((viewport.x - edge * 2 - 16) / 224)))
	_footer.vertical = viewport.x < 760
	_footer.add_theme_constant_override("separation", 8 if _footer.vertical else 16)
