extends Control
## Targeted inventory for DNA items; no generic legacy consumables are consumed.
const Items = preload("res://Scripts/World/BreedDnaItems.gd")
const Roster = preload("res://Scripts/UI/BreederRosterRules.gd")
const IDS := ["breed_dna_01", "breed_dna_10", "breed_dna_50", "breed_dna_100"]
var _item: OptionButton
var _mutant: OptionButton
var _status: Label
var _use: Button
var _ids: Array[String] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.035, 0.05, 0.97)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 24)
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	var title := Label.new()
	title.text = "INVENTORY · BREED DNA"
	column.add_child(title)
	var hint := Label.new()
	hint.text = "Select an item and an owned mutant. Breeding mutants cannot use DNA items. Other inventory items are not yet available here."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(hint)
	_item = OptionButton.new()
	column.add_child(_item)
	_mutant = OptionButton.new()
	column.add_child(_mutant)
	_item.item_selected.connect(func(_index: int) -> void: _sync_use_state())
	_mutant.item_selected.connect(func(_index: int) -> void: _sync_use_state())
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_status)
	_use = Button.new()
	_use.text = "USE DNA ITEM"
	_use.pressed.connect(_on_use)
	column.add_child(_use)
	var close := Button.new()
	close.text = "CLOSE"
	close.pressed.connect(queue_free)
	column.add_child(close)
	_refresh()

func _refresh() -> void:
	var selected_item: int = _item.selected
	var selected_uid: String = _ids[_mutant.selected] if _mutant.selected >= 0 and _mutant.selected < _ids.size() else ""
	_item.clear()
	for id in IDS:
		var info: Dictionary = Items.item_data(id)
		var label: String = "%s · owned %d" % [info.name, GameManager.get_inventory_count(id)]
		var icon: Texture2D = load(str(info.icon)) as Texture2D if ResourceLoader.exists(str(info.icon)) else null
		if icon:
			_item.add_icon_item(icon, label)
		else:
			_item.add_item(label)
	_mutant.clear()
	_ids.clear()
	var busy: Dictionary = GameManager.get_breeder_busy_uids()
	var counts: Dictionary = Roster.uid_counts(GameManager.owned_mutants)
	if busy.get("ok", false):
		for mutant in GameManager.owned_mutants:
			if not mutant is Dictionary:
				continue
			var uid: Variant = mutant.get("uid")
			var dna: int = Roster.dna(mutant)
			if not uid is String or int(counts.get(uid, 0)) != 1 or uid in busy.uids or dna < 0 or dna >= 100:
				continue
			_ids.append(uid)
			_mutant.add_item("%s · %s · DNA %d%%" % [str(mutant.get("name", "Mutant")), uid, dna])
	if selected_item >= 0 and selected_item < IDS.size():
		_item.select(selected_item)
	var selected_mutant: int = _ids.find(selected_uid)
	if selected_mutant >= 0:
		_mutant.select(selected_mutant)
	_sync_use_state()
	if not busy.get("ok", false):
		_status.text = "Breeder state needs review before using items."
	elif _ids.is_empty():
		_status.text = "No available mutants need Breed DNA."
	else:
		_status.text = "Buy Breed DNA items under Shop → Boosters."

func _sync_use_state() -> void:
	if not _use or not _item or not _mutant:
		return
	var index: int = _item.selected
	_use.disabled = _mutant.selected < 0 or _mutant.selected >= _ids.size() or index < 0 or index >= IDS.size() or GameManager.get_inventory_count(IDS[index]) <= 0

## Optional caller target, after the view has entered the tree. The transaction
## still rechecks current ownership, DNA and breeder locks when used.
func select_mutant(uid: String) -> void:
	var index: int = _ids.find(uid)
	if index >= 0:
		_mutant.select(index)
		_sync_use_state()

func _on_use() -> void:
	var selected: int = _mutant.selected
	var item_index: int = _item.selected
	if selected < 0 or selected >= _ids.size() or item_index < 0 or item_index >= IDS.size():
		return
	var result: Dictionary = GameManager.use_breed_dna_item(_ids[selected], IDS[item_index])
	_refresh()
	if result.get("ok", false):
		_status.text = "Breed DNA is now %d%%." % int(result.dna)
		preload("res://Scripts/UI/VFXOneShot.gd").screen_accent(self, "reward", 1)
		if not result.get("primary_written", false):
			_status.text += " Warning: primary save failed; backup written."
	else:
		_status.text = "Could not use item: %s" % str(result.get("reason", "unavailable"))
