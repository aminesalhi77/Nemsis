extends Node

const GAME_DATA_PATH: String = "res://Data/game_data.json"
const MUTANTS_DATA_PATH: String = "res://Data/mutants.json"

# Economy signals
signal gold_changed(new_amount: int)
signal purchase_failed(reason: String)

# Building & Progression signals
signal buildings_updated()
signal building_upgraded(building: Building, new_level: int)
signal town_hall_level_changed(new_level: int)
signal style_score_changed(new_score: int, bonus_multiplier: float)

# Quest & Inventory signals
signal quest_updated(quest: Dictionary)
signal quest_completed(quest: Dictionary, reward_gold: int)
signal mutants_inventory_changed()

@export_group("Economy")
@export var starting_gold: int = 2000
@export var tick_interval: float = 5.0

var current_gold: int = 2000
var placed_buildings: Array[Building] = []

# Style Score & Generation Multiplier (+5% per 10 Style Score points)
var style_score: int = 0
var gold_generation_multiplier: float = 1.0

# Player Mutant Roster: stores mutant IDs (e.g. "mutant_001" or spliced "hybrid_001")
var owned_mutants: Array[String] = []
var mutant_catalog: Dictionary = {} # mutant_id -> Dictionary
var game_data: Dictionary = {}
var _hybrid_counter: int = 0

# Active Quest State
var current_quest: Dictionary = {
	"id": "upgrade_th",
	"desc": "Upgrade Town Hall to Lv2",
	"progress": 1,
	"target": 2,
	"reward": 1000,
	"completed": false
}

var _quest_chain: Array[Dictionary] = [
	{
		"id": "upgrade_th",
		"desc": "Upgrade Town Hall to Lv2",
		"progress": 1,
		"target": 2,
		"reward": 1000,
		"completed": false
	},
	{
		"id": "splice_tier2",
		"desc": "Splice a Tier 2 Hybrid Mutant",
		"progress": 0,
		"target": 1,
		"reward": 1000,
		"completed": false
	},
	{
		"id": "upgrade_any_3",
		"desc": "Upgrade Buildings 3 Times",
		"progress": 0,
		"target": 3,
		"reward": 1000,
		"completed": false
	}
]
var _quest_index: int = 0
var _timer: Timer

func _ready() -> void:
	randomize()
	current_gold = starting_gold
	_load_static_data()
	_seed_starting_mutants(10)

	gold_changed.emit(current_gold)
	quest_updated.emit(current_quest)

	_timer = Timer.new()
	_timer.wait_time = tick_interval
	_timer.autostart = true
	_timer.one_shot = false
	_timer.timeout.connect(_on_tick)
	add_child(_timer)

func _load_static_data() -> void:
	if FileAccess.file_exists(GAME_DATA_PATH):
		var g_file := FileAccess.open(GAME_DATA_PATH, FileAccess.READ)
		if g_file:
			var g_json := JSON.new()
			if g_json.parse(g_file.get_as_text()) == OK and g_json.data is Dictionary:
				game_data = g_json.data
			g_file.close()

	var raw_mutants: Array = []
	if FileAccess.file_exists(MUTANTS_DATA_PATH):
		var m_file := FileAccess.open(MUTANTS_DATA_PATH, FileAccess.READ)
		if m_file:
			var m_json := JSON.new()
			if m_json.parse(m_file.get_as_text()) == OK:
				if m_json.data is Dictionary and m_json.data.has("mutants"):
					raw_mutants = m_json.data["mutants"]
				elif m_json.data is Array:
					raw_mutants = m_json.data
			m_file.close()

	if raw_mutants.is_empty() and game_data.has("mutants") and game_data["mutants"] is Array:
		raw_mutants = game_data["mutants"]

	for entry in raw_mutants:
		if entry is Dictionary and entry.has("id"):
			mutant_catalog[str(entry["id"])] = entry

func _seed_starting_mutants(count: int) -> void:
	owned_mutants.clear()
	var tier1_ids: Array[String] = []
	for m_id in mutant_catalog.keys():
		var info: Dictionary = mutant_catalog[m_id]
		if int(info.get("tier", 1)) == 1:
			tier1_ids.append(str(m_id))

	tier1_ids.shuffle()
	for i in range(mini(count, tier1_ids.size())):
		owned_mutants.append(tier1_ids[i])

	mutants_inventory_changed.emit()

# --- BUILDING REGISTRATION & ACTIVE STORAGE ECONOMY ---

func register_building(building: Building) -> void:
	if not building:
		return
	if building not in placed_buildings:
		placed_buildings.append(building)
		if not building.upgraded.is_connected(_on_building_upgraded):
			building.upgraded.connect(_on_building_upgraded)
		_refresh_town_hall_and_quests()
		buildings_updated.emit()

func unregister_building(building: Building) -> void:
	if not building:
		return
	placed_buildings.erase(building)
	_refresh_town_hall_and_quests()
	buildings_updated.emit()

func _on_tick() -> void:
	# Active Collection Loop: Buildings accumulate gold inside their local storage up to max_storage
	# instead of passively crediting the player's global balance!
	for building in placed_buildings:
		if is_instance_valid(building) and not building.is_ghost:
			building.accumulate_tick_income(gold_generation_multiplier)

func set_style_score(new_score: int) -> void:
	style_score = maxi(0, new_score)
	# Every 10 Style Score points grants +5% passive gold generation multiplier
	@warning_ignore("integer_division")
	var bonus_tiers: int = style_score / 10
	gold_generation_multiplier = 1.0 + (float(bonus_tiers) * 0.05)
	style_score_changed.emit(style_score, gold_generation_multiplier)

func get_town_hall_level() -> int:
	var highest: int = 0
	for building in placed_buildings:
		if is_instance_valid(building) and not building.is_ghost:
			var b_key: String = building.building_name.to_lower().replace(" ", "")
			if b_key == "townhall":
				highest = maxi(highest, building.current_level)
	# Default to 1 if no Town Hall has been placed yet so UI displays "Requires Town Hall Level 2" cleanly,
	# or return actual highest level when placed.
	return highest if highest > 0 else 1

func has_placed_town_hall() -> bool:
	for building in placed_buildings:
		if is_instance_valid(building) and not building.is_ghost:
			if building.building_name.to_lower().replace(" ", "") == "townhall":
				return true
	return false

# --- GOLD TRANSACTIONS ---

func spend_gold(amount: int) -> bool:
	if amount <= 0:
		return true
	if current_gold >= amount:
		current_gold -= amount
		gold_changed.emit(current_gold)
		return true
	else:
		purchase_failed.emit("Not enough Gold! Need %d Gold." % amount)
		return false

func add_gold(amount: int) -> void:
	if amount <= 0:
		return
	current_gold += amount
	gold_changed.emit(current_gold)

# --- QUEST SYSTEM ---

func _on_building_upgraded(building: Building, new_level: int) -> void:
	building_upgraded.emit(building, new_level)
	if building and building.building_name.to_lower().replace(" ", "") == "townhall":
		town_hall_level_changed.emit(get_town_hall_level())

	if not bool(current_quest.get("completed", false)):
		var q_id: String = str(current_quest.get("id", ""))
		if q_id == "upgrade_th" and building and building.building_name.to_lower().replace(" ", "") == "townhall":
			current_quest["progress"] = maxi(int(current_quest.get("progress", 0)), new_level)
			_evaluate_quest_completion()
		elif q_id == "upgrade_any_3":
			current_quest["progress"] = int(current_quest.get("progress", 0)) + 1
			_evaluate_quest_completion()

	buildings_updated.emit()

func _refresh_town_hall_and_quests() -> void:
	var th_lv: int = get_town_hall_level()
	town_hall_level_changed.emit(th_lv)

	if not bool(current_quest.get("completed", false)) and str(current_quest.get("id", "")) == "upgrade_th":
		var real_lv: int = th_lv if has_placed_town_hall() else 0
		if real_lv != int(current_quest.get("progress", 0)):
			current_quest["progress"] = real_lv
			_evaluate_quest_completion()

func _notify_mutant_spliced() -> void:
	if not bool(current_quest.get("completed", false)) and str(current_quest.get("id", "")) == "splice_tier2":
		current_quest["progress"] = int(current_quest.get("progress", 0)) + 1
		_evaluate_quest_completion()

func _evaluate_quest_completion() -> void:
	var prog: int = int(current_quest.get("progress", 0))
	var targ: int = int(current_quest.get("target", 1))
	quest_updated.emit(current_quest)

	if prog >= targ and not bool(current_quest.get("completed", false)):
		current_quest["completed"] = true
		var reward: int = int(current_quest.get("reward", 1000))
		add_gold(reward)
		quest_completed.emit(current_quest.duplicate(), reward)

		# Advance to next quest in chain if available
		if _quest_index + 1 < _quest_chain.size():
			_quest_index += 1
			current_quest = _quest_chain[_quest_index].duplicate()
			quest_updated.emit(current_quest)

# --- MUTANT INVENTORY & DNA SPLICER LOGIC ---

func get_mutant_data(mutant_id: String) -> Dictionary:
	return mutant_catalog.get(mutant_id, {})

func get_owned_mutants_by_tier(tier: int = 1) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for idx in range(owned_mutants.size()):
		var m_id: String = owned_mutants[idx]
		var data: Dictionary = get_mutant_data(m_id)
		if not data.is_empty() and int(data.get("tier", 1)) == tier:
			var entry: Dictionary = data.duplicate()
			entry["inventory_index"] = idx
			list.append(entry)
	return list

func get_all_owned_mutant_dicts() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for m_id in owned_mutants:
		var data: Dictionary = get_mutant_data(m_id)
		if not data.is_empty():
			list.append(data)
	return list

func preview_hybrid(mutant_id_a: String, mutant_id_b: String) -> Dictionary:
	var data_a: Dictionary = get_mutant_data(mutant_id_a)
	var data_b: Dictionary = get_mutant_data(mutant_id_b)
	if data_a.is_empty() or data_b.is_empty():
		return {}

	var elem_a: String = str(data_a.get("element", "Pyro"))
	var elem_b: String = str(data_b.get("element", "Aqua"))
	var pair: Array[String] = [elem_a, elem_b]
	pair.sort()
	var recipe_key: String = "%s+%s" % [pair[0], pair[1]]

	var rules: Dictionary = game_data.get("splicing_rules", {})
	var hybrids: Dictionary = rules.get("hybrids", {})
	var recipe: Dictionary = hybrids.get(recipe_key, {
		"name": "%s-%s Chimera" % [elem_a, elem_b],
		"family": "%s-%s" % [str(data_a.get("family", "Mutant")), str(data_b.get("family", "Hybrid"))],
		"element": elem_a,
		"bonus_mult": 1.40
	})

	var mult: float = float(recipe.get("bonus_mult", 1.40))
	var avg_hp: float = (float(data_a.get("hp", 200)) + float(data_b.get("hp", 200))) * 0.5
	var avg_atk: float = (float(data_a.get("attack", 35)) + float(data_b.get("attack", 35))) * 0.5
	var avg_def: float = (float(data_a.get("defense", 15)) + float(data_b.get("defense", 15))) * 0.5
	var avg_spd: float = (float(data_a.get("speed", 50)) + float(data_b.get("speed", 50))) * 0.5

	return {
		"name": str(recipe.get("name", "Tier 2 Hybrid")),
		"family": str(recipe.get("family", "Hybrid")),
		"tier": 2,
		"hp": clampi(int(round(avg_hp * mult)), 140, 750),
		"attack": clampi(int(round(avg_atk * mult)), 18, 120),
		"defense": clampi(int(round(avg_def * mult)), 4, 60),
		"speed": clampi(int(round(avg_spd * 1.15)), 12, 125),
		"element": str(recipe.get("element", elem_a)),
		"trait": str(data_a.get("trait", "Stoic")),
		"parents": [str(data_a.get("name", "")), str(data_b.get("name", ""))]
	}

func splice_mutants(inv_index_a: int, inv_index_b: int, splice_cost: int = 1000) -> Dictionary:
	if inv_index_a == inv_index_b:
		purchase_failed.emit("Select two distinct Tier 1 mutants to splice!")
		return {}
	if inv_index_a < 0 or inv_index_a >= owned_mutants.size() or inv_index_b < 0 or inv_index_b >= owned_mutants.size():
		purchase_failed.emit("Invalid mutant selection!")
		return {}

	var id_a: String = owned_mutants[inv_index_a]
	var id_b: String = owned_mutants[inv_index_b]
	var preview: Dictionary = preview_hybrid(id_a, id_b)
	if preview.is_empty():
		return {}

	if not spend_gold(splice_cost):
		return {}

	# Remove higher index first so the lower index does not shift
	var first_remove: int = maxi(inv_index_a, inv_index_b)
	var second_remove: int = mini(inv_index_a, inv_index_b)
	owned_mutants.remove_at(first_remove)
	owned_mutants.remove_at(second_remove)

	_hybrid_counter += 1
	var new_id: String = "hybrid_t2_%03d" % _hybrid_counter
	preview["id"] = new_id
	mutant_catalog[new_id] = preview
	owned_mutants.append(new_id)

	mutants_inventory_changed.emit()
	_notify_mutant_spliced()
	return preview
