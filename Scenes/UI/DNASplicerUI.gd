extends CanvasLayer
class_name DNASplicerUI

const UIManagerScript = preload("res://UIManager.gd")
const UIResponsiveScript = preload("res://Scripts/UI/UIResponsive.gd")
const ConfirmDialogScript = preload("res://Scenes/UI/ConfirmationDialog.gd")
const SPLICE_COST: int = 1000

@onready var backdrop: ColorRect = get_node_or_null("ModalBackdrop") as ColorRect
@onready var panel: PanelContainer = get_node_or_null("PanelContainer") as PanelContainer
@onready var close_button: Button = get_node_or_null("PanelContainer/VBoxContainer/HeaderBar/CloseButton") as Button
@onready var slot_a_option: OptionButton = get_node_or_null("PanelContainer/VBoxContainer/SlotsRow/SlotACol/SlotAOption") as OptionButton
@onready var slot_b_option: OptionButton = get_node_or_null("PanelContainer/VBoxContainer/SlotsRow/SlotBCol/SlotBOption") as OptionButton
@onready var slot_a_stats: Label = get_node_or_null("PanelContainer/VBoxContainer/SlotsRow/SlotACol/SlotAStats") as Label
@onready var slot_b_stats: Label = get_node_or_null("PanelContainer/VBoxContainer/SlotsRow/SlotBCol/SlotBStats") as Label
@onready var preview_label: Label = get_node_or_null("PanelContainer/VBoxContainer/PreviewPanel/PreviewLabel") as Label
@onready var splice_button: Button = get_node_or_null("PanelContainer/VBoxContainer/ActionRow/SpliceButton") as Button
@onready var manage_building_button: Button = get_node_or_null("PanelContainer/VBoxContainer/ActionRow/ManageBuildingButton") as Button
@onready var result_label: Label = get_node_or_null("PanelContainer/VBoxContainer/ResultLabel") as Label

var active_splicer_building: Building = null
var _tier1_choices: Array[Dictionary] = []

func _ready() -> void:
	var ui_theme: Theme = UIManagerScript.create_mobile_theme()
	if panel:
		panel.theme = ui_theme
		panel.add_theme_stylebox_override("panel", UIManagerScript.create_panel_stylebox(18.0, 14.0))
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var relayout_splicer: Callable = func() -> void:
		if not panel:
			return
		var vp_now: Vector2 = UIResponsiveScript.viewport_size()
		var stacked: bool = vp_now.x < 560.0
		var des: Vector2 = Vector2(520, 620) if stacked else Vector2(760, 500)
		var fitted: Vector2 = UIResponsiveScript.fit_panel(panel, des, 14.0)
		var title_lbl: Label = get_node_or_null("PanelContainer/VBoxContainer/HeaderBar/TitleLabel") as Label
		if title_lbl:
			title_lbl.clip_text = true
			title_lbl.add_theme_font_size_override("font_size", 16 if stacked else 24)
		var slots_row: BoxContainer = get_node_or_null("PanelContainer/VBoxContainer/SlotsRow") as BoxContainer
		if slots_row:
			slots_row.vertical = stacked
			slots_row.add_theme_constant_override("separation", 10 if stacked else 20)
		var action_row: BoxContainer = get_node_or_null("PanelContainer/VBoxContainer/ActionRow") as BoxContainer
		if action_row:
			action_row.vertical = stacked
			action_row.add_theme_constant_override("separation", 8 if stacked else 16)
		var full_w: float = maxf(180.0, fitted.x - 48.0)
		if splice_button:
			splice_button.custom_minimum_size = Vector2(full_w if stacked else 260.0, 46.0 if stacked else 52.0)
		if manage_building_button:
			manage_building_button.custom_minimum_size = Vector2(full_w if stacked else 200.0, 46.0 if stacked else 52.0)
	relayout_splicer.call()
	get_viewport().size_changed.connect(relayout_splicer)
	var preview_pnl: PanelContainer = get_node_or_null("PanelContainer/VBoxContainer/PreviewPanel") as PanelContainer
	if preview_pnl:
		preview_pnl.add_theme_stylebox_override("panel", UIManagerScript.create_panel_stylebox(12.0, 10.0))
	if backdrop:
		backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
		backdrop.gui_input.connect(func(event: InputEvent):
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				close_splicer()
				backdrop.accept_event()
		)

	if close_button:
		UIManagerScript.style_close_button(close_button, Vector2(40, 40))
		close_button.tooltip_text = "Close DNA Splicer"
		close_button.pressed.connect(close_splicer)
	if splice_button:
		splice_button.pressed.connect(_on_splice_pressed)
	if manage_building_button:
		manage_building_button.pressed.connect(_on_manage_building_pressed)
	if slot_a_option:
		slot_a_option.item_selected.connect(func(_idx: int): _update_preview())
	if slot_b_option:
		slot_b_option.item_selected.connect(func(_idx: int): _update_preview())

	GameManager.mutants_inventory_changed.connect(_on_inventory_changed)
	GameManager.gold_changed.connect(func(_g: int): _update_preview())

	hide_all()

func open_splicer(building_node: Building = null) -> void:
	active_splicer_building = building_node
	result_label.text = ""
	_populate_dropdowns()
	backdrop.show()
	panel.show()

func close_splicer() -> void:
	hide_all()

func hide_all() -> void:
	panel.hide()
	backdrop.hide()

func _on_inventory_changed() -> void:
	if panel.visible:
		_populate_dropdowns()

func _populate_dropdowns() -> void:
	slot_a_option.clear()
	slot_b_option.clear()
	_tier1_choices = GameManager.get_owned_mutants_by_tier(1)

	if _tier1_choices.is_empty():
		slot_a_option.add_item("No Tier 1 Mutants Owned")
		slot_b_option.add_item("No Tier 1 Mutants Owned")
		slot_a_option.disabled = true
		slot_b_option.disabled = true
		_update_preview()
		return

	slot_a_option.disabled = false
	slot_b_option.disabled = false

	for i in range(_tier1_choices.size()):
		var m: Dictionary = _tier1_choices[i]
		var label_txt: String = "%s [%s | %s]" % [
			str(m.get("name", "Mutant")),
			str(m.get("element", "Pyro")),
			str(m.get("trait", "Stoic"))
		]
		slot_a_option.add_item(label_txt, i)
		slot_b_option.add_item(label_txt, i)

	slot_a_option.selected = 0
	slot_b_option.selected = 1 if _tier1_choices.size() > 1 else 0
	_update_preview()

func _update_preview() -> void:
	if _tier1_choices.size() < 2:
		slot_a_stats.text = "Need at least 2 Tier 1 mutants in roster."
		slot_b_stats.text = "Owned Tier 1 count: %d" % _tier1_choices.size()
		preview_label.text = "Collect at least two Tier 1 Pureblood mutants to splice a Tier 2 Hybrid."
		splice_button.disabled = true
		splice_button.text = "Splice (%d Gold)" % SPLICE_COST
		return

	var idx_a: int = slot_a_option.selected
	var idx_b: int = slot_b_option.selected
	if idx_a < 0 or idx_a >= _tier1_choices.size() or idx_b < 0 or idx_b >= _tier1_choices.size():
		splice_button.disabled = true
		return

	var m_a: Dictionary = _tier1_choices[idx_a]
	var m_b: Dictionary = _tier1_choices[idx_b]

	slot_a_stats.text = "HP %d | ATK %d | DEF %d | SPD %d\nFamily: %s  |  Trait: %s" % [
		int(m_a.get("hp", 0)), int(m_a.get("attack", 0)), int(m_a.get("defense", 0)), int(m_a.get("speed", 0)),
		str(m_a.get("family", "")), str(m_a.get("trait", "Stoic"))
	]
	slot_b_stats.text = "HP %d | ATK %d | DEF %d | SPD %d\nFamily: %s  |  Trait: %s" % [
		int(m_b.get("hp", 0)), int(m_b.get("attack", 0)), int(m_b.get("defense", 0)), int(m_b.get("speed", 0)),
		str(m_b.get("family", "")), str(m_b.get("trait", "Stoic"))
	]

	if idx_a == idx_b:
		preview_label.text = "Select TWO DIFFERENT Tier 1 mutants in Slot A and Slot B to fuse their DNA!"
		splice_button.disabled = true
		splice_button.text = "Select 2 Distinct Mutants"
		return

	var hybrid: Dictionary = GameManager.preview_hybrid_from_dicts(m_a, m_b)
	if hybrid.is_empty():
		preview_label.text = "Incompatible DNA strands."
		splice_button.disabled = true
		return

	preview_label.text = "Tier 2 Outcome: %s [%s]\nProjected Stats: HP %d | ATK %d | DEF %d | SPD %d | Trait: %s" % [
		str(hybrid.get("name", "Hybrid")),
		str(hybrid.get("element", "Pyro")),
		int(hybrid.get("hp", 0)),
		int(hybrid.get("attack", 0)),
		int(hybrid.get("defense", 0)),
		int(hybrid.get("speed", 0)),
		str(hybrid.get("trait", "Stoic"))
	]

	var can_afford: bool = GameManager.current_gold >= SPLICE_COST
	splice_button.disabled = not can_afford
	splice_button.text = "Splice (%d Gold)" % SPLICE_COST if can_afford else "Splice (%d Gold - Need Gold)" % SPLICE_COST

func _on_splice_pressed() -> void:
	var idx_a: int = slot_a_option.selected
	var idx_b: int = slot_b_option.selected
	if idx_a < 0 or idx_b < 0 or idx_a == idx_b or idx_a >= _tier1_choices.size() or idx_b >= _tier1_choices.size():
		return

	var inv_a: int = int(_tier1_choices[idx_a].get("inventory_index", -1))
	var inv_b: int = int(_tier1_choices[idx_b].get("inventory_index", -1))
	var name_a: String = str(_tier1_choices[idx_a].get("name", "Mutant A"))
	var name_b: String = str(_tier1_choices[idx_b].get("name", "Mutant B"))

	ConfirmDialogScript.prompt(self, "Spend %d Gold and fuse %s + %s into a Tier 2 Hybrid?" % [SPLICE_COST, name_a, name_b], func():
		var created_hybrid: Dictionary = GameManager.splice_mutants(inv_a, inv_b, SPLICE_COST)
		if not created_hybrid.is_empty():
			result_label.text = "SUCCESS! Spliced Tier 2 %s [%s] — added to your Battle Squad!" % [
				str(created_hybrid.get("name", "Hybrid")),
				str(created_hybrid.get("element", ""))
			]
			result_label.add_theme_color_override("font_color", Color("6bff95"))
			_populate_dropdowns()
	)

func _on_manage_building_pressed() -> void:
	var target: Building = active_splicer_building
	close_splicer()
	if target and is_instance_valid(target):
		var world_map: Node = get_parent()
		if world_map:
			var hud: Node = world_map.get_node_or_null("CanvasLayer")
			if hud:
				var info_panel: BuildingInfoPanel = hud.get_node_or_null("BuildingInfoPanel") as BuildingInfoPanel
				if info_panel:
					info_panel.open_panel(target)

func _unhandled_input(event: InputEvent) -> void:
	if panel.visible and event.is_action_pressed("ui_cancel"):
		close_splicer()
		get_viewport().set_input_as_handled()
