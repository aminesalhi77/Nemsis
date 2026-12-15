extends Node

const BuildingPurchaseLimits = preload("res://Scripts/World/BuildingPurchaseLimits.gd")
const BreederLocks = preload("res://Scripts/World/BreederLocks.gd")
const BreedDnaItemTransaction = preload("res://Scripts/World/BreedDnaItemTransaction.gd")
const BreederBattleRewards = preload("res://Scripts/World/BreederBattleRewards.gd")

const GAME_DATA_PATH: String = "res://Data/game_data.json"
const MUTANTS_DATA_PATH: String = "res://Data/mutants.json"
const MAX_MUTANT_LEVEL: int = 50
const BASE_GOLD_CAPACITY: int = 3500

# Economy & Currency Signals
signal gold_changed(new_amount: int)
signal gems_changed(new_amount: int)
signal gold_cap_changed(current_gold: int, max_gold_cap: int)
signal builders_changed(available: int, total: int)
signal purchase_failed(reason: String)

# Building & Progression Signals
signal buildings_updated()
signal building_upgraded(building: Building, new_level: int)
signal town_hall_level_changed(new_level: int)
signal style_score_changed(new_score: int, bonus_multiplier: float)

signal gold_collected(amount: int)
signal gold_collected_from_building(amount: int)

# Quest, Arena, Faction, Mailbox & Inventory Signals
signal quest_updated(quest: Dictionary)
signal quest_completed(quest: Dictionary, reward_gold: int)
signal mutants_inventory_changed()
signal mutant_leveled_up(mutant_dict: Dictionary, new_level: int)
signal faction_changed(new_faction: String)
signal inventory_changed()
signal mailbox_updated()
signal daily_deal_updated()
signal arena_league_changed(wins: int, league: Dictionary)
signal arena_i_progress_changed(highest_cleared: int)
signal daily_login_available(streak_day: int, reward_gold: int, reward_gems: int)

@export_group("Economy")
@export var starting_gold: int = 2000
@export var starting_gems: int = 50
@export var tick_interval: float = 5.0

var current_gold: int = 2000
var premium_gems: int = 50
var max_gold_capacity: int = BASE_GOLD_CAPACITY

# Task 4: Faction Town Halls (Pyro, Tide, Sylvan, Aether, Umbra, Mecha, Prism)
var selected_faction: String = "Pyro"

# Task 16: Consumable & Booster Inventory System
# Serialized individually: upgrades and contents must never collapse into a count.
# Variant preserves unexpected future/corrupt data rather than overwriting it.
var stored_buildings: Variant = []

var inventory: Dictionary = {
	"speed_potion": 2,
	"gold_booster": 1,
	"xp_tome": 2,
	"gem_pouch": 1
}

# Task 13: Daily Shop Deal State (refreshes every 24h)
var daily_deal_state: Dictionary = {}

# Task 15: Notification Mailbox Rewards Queue
var mailbox_messages: Array[Dictionary] = [
	{
		"id": "welcome_gift",
		"title": "Sanctuary Council Welcome Gift",
		"gold": 400,
		"gems": 10,
		"claimed": false
	}
]

# Builders System
var builders_total: int = 1
var placed_buildings: Array[Building] = []

# Style Score & Generation Multiplier (+5% per 10 Style Score + +1% per Achievement)
var style_score: int = 0
var gold_generation_multiplier: float = 1.0

# Arena Leagues
var arena_wins: int = 0
# Preserve malformed/future values on load instead of silently resetting them.
var arena_i_highest_cleared: Variant = 0

func get_arena_i_progress() -> Dictionary:
	var value: Variant = arena_i_highest_cleared
	if not (value is int or value is float) or not is_finite(float(value)) or float(value) != floor(float(value)) or float(value) < 0 or float(value) > 100:
		return {"ok": false, "reason": "invalid_campaign_progress"}
	return {"ok": true, "highest_cleared": int(value)}

# Trophy / Achievement Tracking
var total_battles_won: int:
	get:
		return arena_wins

# Player Mutant Roster: Array of Mutant Instance Dictionaries so each mutant tracks its own level/xp/rarity!
var owned_mutants: Array = []
var mutant_catalog: Dictionary = {} # template_id -> Dictionary
var game_data: Dictionary = {}
var _hybrid_counter: int = 0
var _mutant_instance_counter: int = 0

# Snapshots persisted across scene transitions & user://savegame.json
# Existing saves remain grounded unless a future migration explicitly changes this.
var world_layout: String = "floating_islands_v2" # Fresh games; legacy saves retain their stored layout.
var fine_grid_offer_shown: bool = false # Session only; never serialized.
var saved_buildings_snapshot: Array = []
var saved_obstacles_snapshot: Array = []
var has_restored_world_once: bool = false

# Daily Login State
var daily_login_state: Dictionary = {
	"last_claim_date": "",
	"streak": 0
}
var pending_daily_reward: Dictionary = {}

# Quest Chain: 1. Place Gold Mine -> 2. Collect 500 Gold -> 3. Upgrade Town Hall -> 4. Splice/Merge Hybrid -> 5. Win 3 Arena Battles
var _quest_chain: Array[Dictionary] = [
	{
		"id": "place_gold_mine",
		"desc": "Place a Gold Mine",
		"progress": 0,
		"target": 1,
		"reward": 500,
		"gem_reward": 5,
		"completed": false
	},
	{
		"id": "collect_500_gold",
		"desc": "Collect 500 Gold from Buildings",
		"progress": 0,
		"target": 500,
		"reward": 750,
		"gem_reward": 5,
		"completed": false
	},
	{
		"id": "upgrade_th",
		"desc": "Upgrade Town Hall to Lv2",
		"progress": 1,
		"target": 2,
		"reward": 1000,
		"gem_reward": 10,
		"completed": false
	},
	{
		"id": "splice_tier2",
		"desc": "Splice or Merge a Tier 2 Mutant",
		"progress": 0,
		"target": 1,
		"reward": 1200,
		"gem_reward": 10,
		"completed": false
	},
	{
		"id": "win_3_battles",
		"desc": "Win 3 Colosseum Battles",
		"progress": 0,
		"target": 3,
		"reward": 1500,
		"gem_reward": 15,
		"completed": false
	}
]
var _quest_index: int = 0
var current_quest: Dictionary = {}
var _timer: Timer

func _ready() -> void:
	randomize()
	current_gold = starting_gold
	premium_gems = starting_gems
	current_quest = _quest_chain[0].duplicate(true)

	_load_static_data()
	_seed_starting_mutants(10)
	_check_daily_login()
	_ensure_daily_deal_fresh()
	if AchievementManager and not AchievementManager.achievement_unlocked.is_connected(_on_achievement_unlocked_mail):
		AchievementManager.achievement_unlocked.connect(_on_achievement_unlocked_mail)

	gold_changed.emit(current_gold)
	gems_changed.emit(premium_gems)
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

func _create_mutant_instance(template_dict: Dictionary) -> Dictionary:
	_mutant_instance_counter += 1
	var inst: Dictionary = template_dict.duplicate(true)
	var default_id: String = str(mutant_catalog.keys()[0]) if not mutant_catalog.is_empty() else "mutant_085"
	var tpl_id: String = str(template_dict.get("template_id", template_dict.get("id", default_id)))
	if mutant_catalog.has(tpl_id):
		var canonical: Dictionary = mutant_catalog[tpl_id]
		if not inst.has("sheet_prefix") or str(inst.get("sheet_prefix", "")).is_empty():
			inst["sheet_prefix"] = str(canonical.get("sheet_prefix", ""))
		if not inst.has("attack_type") or str(inst.get("attack_type", "")).is_empty():
			inst["attack_type"] = str(canonical.get("attack_type", "Melee"))
	_sync_reviewed_identity(inst, tpl_id)
	inst["template_id"] = tpl_id
	inst["uid"] = "m_uid_%04d" % _mutant_instance_counter
	inst["level"] = clampi(int(inst.get("level", 1)), 1, MAX_MUTANT_LEVEL)
	inst["xp"] = maxi(0, int(inst.get("xp", 0)))
	inst["rarity"] = str(inst.get("rarity", "Epic"))
	inst["tier"] = maxi(1, int(inst.get("tier", 1)))
	if not inst.has("sheet_prefix") or str(inst.get("sheet_prefix", "")).is_empty():
		inst["sheet_prefix"] = CharacterStats.resolve_sheet_prefix(
			str(inst.get("name", "")),
			tpl_id,
			"",
			CharacterStats.Element.NEUTRAL
		)
	return inst

func _sync_reviewed_identity(instance: Dictionary, template_id: String) -> void:
	# Narrow metadata migration only; never replace UID, level, XP, trained stats,
	# costs, formation membership, or generated hybrid/merged identities.
	if template_id not in ["mutant_011", "mutant_063"] or int(instance.get("tier", 1)) >= 2:
		return
	var canonical: Dictionary = mutant_catalog.get(template_id, {})
	for key in ["rarity", "genes", "gene_attacks"]:
		if canonical.has(key):
			var value: Variant = canonical[key]
			instance[key] = value.duplicate(true) if value is Array or value is Dictionary else value

# Shop-only larva definitions must not change starter or daily reward pools.
func _legacy_mutant_ids() -> Array:
	var ids: Array = []
	for mutant_id in mutant_catalog:
		if not bool((mutant_catalog[mutant_id] as Dictionary).get("shop_larva_only", false)):
			ids.append(mutant_id)
	return ids

func _seed_starting_mutants(count: int) -> void:
	owned_mutants.clear()
	var tier1_templates: Array[Dictionary] = []
	for m_id in mutant_catalog.keys():
		var info: Dictionary = mutant_catalog[m_id]
		if int(info.get("tier", 1)) == 1 and not bool(info.get("shop_larva_only", false)):
			tier1_templates.append(info)

	tier1_templates.shuffle()
	# Seed 7 distinct random mutants + 3 identical copies of the first one so Merge (3 identical -> T2) is immediately testable!
	if not tier1_templates.is_empty():
		var triple_template: Dictionary = tier1_templates[0]
		for _c in range(3):
			owned_mutants.append(_create_mutant_instance(triple_template))

	var idx: int = 1
	while owned_mutants.size() < count and idx < tier1_templates.size():
		owned_mutants.append(_create_mutant_instance(tier1_templates[idx]))
		idx += 1

	mutants_inventory_changed.emit()

# --- SAVE / LOAD INTEGRATION ---

func apply_loaded_save_data(data: Dictionary) -> void:
	var saved_layout: String = str(data.get("world_layout", "grounded"))
	world_layout = saved_layout if saved_layout in ["floating_islands_v1", "floating_islands_v2"] else "grounded"
	selected_faction = str(data.get("selected_faction", selected_faction))
	current_gold = int(data.get("current_gold", starting_gold))
	premium_gems = int(data.get("premium_gems", starting_gems))
	arena_wins = int(data.get("arena_wins", 0))
	arena_i_highest_cleared = data.get("arena_i_highest_cleared", 0)
	builders_total = maxi(1, int(data.get("builders_total", 1)))
	_hybrid_counter = int(data.get("hybrid_counter", 0))
	_mutant_instance_counter = int(data.get("instance_counter", _mutant_instance_counter))

	stored_buildings = data.get("stored_buildings", []).duplicate(true) if data.get("stored_buildings", []) is Array or data.get("stored_buildings", []) is Dictionary else data.get("stored_buildings", [])
	if data.has("inventory") and data["inventory"] is Dictionary:
		inventory = (data["inventory"] as Dictionary).duplicate(true)
	if data.has("daily_deal_state") and data["daily_deal_state"] is Dictionary:
		daily_deal_state = (data["daily_deal_state"] as Dictionary).duplicate(true)
	if data.has("mailbox_messages") and data["mailbox_messages"] is Array:
		mailbox_messages.clear()
		for msg in data["mailbox_messages"]:
			if msg is Dictionary:
				mailbox_messages.append((msg as Dictionary).duplicate(true))
	_ensure_daily_deal_fresh()

	if data.has("owned_mutants") and data["owned_mutants"] is Array and not (data["owned_mutants"] as Array).is_empty():
		owned_mutants.clear()
		var cat_keys: Array = _legacy_mutant_ids()
		var fallback_idx: int = 0
		for item in data["owned_mutants"]:
			if item is Dictionary:
				var m_dict: Dictionary = (item as Dictionary).duplicate(true)
				var tid: String = str(m_dict.get("template_id", m_dict.get("id", "")))
				var is_hybrid_or_merged: bool = tid.begins_with("hybrid_") or tid.begins_with("merged_") or int(m_dict.get("tier", 1)) >= 2
				if ArenaSquad.is_retired(m_dict):
					# Preserve retired owned instances byte-for-byte; never remap or delete them.
					owned_mutants.append(m_dict)
				elif mutant_catalog.has(tid):
					var canonical: Dictionary = mutant_catalog[tid]
					m_dict["name"] = str(canonical.get("name", m_dict.get("name", "")))
					m_dict["sheet_prefix"] = str(canonical.get("sheet_prefix", ""))
					m_dict["attack_type"] = str(canonical.get("attack_type", m_dict.get("attack_type", "Melee")))
					_sync_reviewed_identity(m_dict, tid)
					owned_mutants.append(m_dict)
				elif is_hybrid_or_merged:
					if not m_dict.has("sheet_prefix") or str(m_dict.get("sheet_prefix", "")).is_empty():
						m_dict["sheet_prefix"] = str(sample_sheet_prefix_for_element(str(m_dict.get("element", "Pyro"))))
					owned_mutants.append(m_dict)
				elif not cat_keys.is_empty():
					# Remap removed legacy mutant IDs cleanly onto the 10 curated HD mutants while keeping player level/xp!
					var mapped_id: String = str(cat_keys[fallback_idx % cat_keys.size()])
					fallback_idx += 1
					var mapped_inst: Dictionary = _create_mutant_instance(mutant_catalog[mapped_id])
					mapped_inst["level"] = clampi(int(m_dict.get("level", 1)), 1, MAX_MUTANT_LEVEL)
					mapped_inst["xp"] = maxi(0, int(m_dict.get("xp", 0)))
					owned_mutants.append(mapped_inst)
			elif item is String:
				if ArenaSquad.is_retired({"id": item}):
					# Keep old string-form ownership too; never replace it with a new mutant.
					owned_mutants.append({"id": item, "template_id": item, "uid": "retired-string-%d" % owned_mutants.size(), "legacy_save_value": item})
				else:
					var tpl: Dictionary = mutant_catalog.get(item, {})
					if not tpl.is_empty():
						owned_mutants.append(_create_mutant_instance(tpl))
		if owned_mutants.is_empty():
			_seed_starting_mutants(10)

	if data.has("buildings_placed") and data["buildings_placed"] is Array:
		saved_buildings_snapshot = (data["buildings_placed"] as Array).duplicate(true)
	if data.has("obstacles_placed") and data["obstacles_placed"] is Array:
		saved_obstacles_snapshot = (data["obstacles_placed"] as Array).duplicate(true)
	has_restored_world_once = not saved_buildings_snapshot.is_empty() or not saved_obstacles_snapshot.is_empty()

	_quest_index = clampi(int(data.get("quest_index", 0)), 0, _quest_chain.size() - 1)
	if data.has("current_quest") and data["current_quest"] is Dictionary and not (data["current_quest"] as Dictionary).is_empty():
		current_quest = (data["current_quest"] as Dictionary).duplicate(true)

	if data.has("daily_login") and data["daily_login"] is Dictionary:
		daily_login_state = (data["daily_login"] as Dictionary).duplicate(true)
	_check_daily_login()

	recalculate_gold_multiplier()
	gold_changed.emit(current_gold)
	gems_changed.emit(premium_gems)
	builders_changed.emit(get_builders_available(), builders_total)
	mutants_inventory_changed.emit()
	quest_updated.emit(current_quest)
	arena_league_changed.emit(arena_wins, get_current_league())
	faction_changed.emit(selected_faction)
	inventory_changed.emit()
	mailbox_updated.emit()
	daily_deal_updated.emit()

func sync_placed_buildings_snapshot() -> void:
	# Only overwrite snapshot when placed_buildings has active live WorldMap instances
	if placed_buildings.is_empty():
		return
	var b_snap: Array = []
	var world_map_ref: Node = null
	for b in placed_buildings:
		if is_instance_valid(b) and not b.is_ghost:
			b_snap.append(b.serialize_building())
			if not world_map_ref and b.get_parent() and b.get_parent().get_parent():
				world_map_ref = b.get_parent().get_parent().get_parent()

	if not b_snap.is_empty() or has_restored_world_once:
		saved_buildings_snapshot = b_snap
		has_restored_world_once = true

	if world_map_ref and world_map_ref.has_node("BuildingManager"):
		var bm: Node = world_map_ref.get_node_or_null("BuildingManager")
		if bm and bm.has_method("serialize_obstacles"):
			saved_obstacles_snapshot = bm.serialize_obstacles()

# --- DAILY LOGIN SYSTEM ---

func _check_daily_login() -> void:
	var today_str: String = Time.get_date_string_from_system()
	var last_date: String = str(daily_login_state.get("last_claim_date", ""))
	if last_date == today_str:
		pending_daily_reward.clear()
		return

	var next_streak: int = int(daily_login_state.get("streak", 0)) + 1
	var reward_gold: int = 350 + (next_streak * 150)
	var reward_gems: int = 5 + mini(25, next_streak * 3)
	pending_daily_reward = {
		"streak": next_streak,
		"gold": reward_gold,
		"gems": reward_gems,
		"date": today_str
	}
	daily_login_available.emit(next_streak, reward_gold, reward_gems)

func claim_daily_login() -> Dictionary:
	if pending_daily_reward.is_empty():
		return {}
	var claimed: Dictionary = pending_daily_reward.duplicate()
	daily_login_state["last_claim_date"] = str(claimed["date"])
	daily_login_state["streak"] = int(claimed["streak"])
	pending_daily_reward.clear()

	# Daily login ignores vault cap Overflow so the player never loses login rewards
	current_gold += int(claimed["gold"])
	gold_changed.emit(current_gold)
	gold_cap_changed.emit(current_gold, max_gold_capacity)
	add_gems(int(claimed["gems"]))

	if SaveManager:
		SaveManager.save_game()
	return claimed

# --- BUILDERS, VAULT CAPACITY & BUILDING REGISTRATION ---

func get_builders_busy() -> int:
	var busy: int = 0
	for b in placed_buildings:
		if is_instance_valid(b) and not b.is_ghost and b.is_upgrading:
			busy += 1
	return busy

func get_builders_available() -> int:
	return maxi(0, builders_total - get_builders_busy())

func get_next_builder_gem_cost() -> int:
	return 25 * builders_total

func buy_builder_hut() -> bool:
	var cost: int = get_next_builder_gem_cost()
	if not spend_gems(cost):
		return false
	builders_total += 1
	builders_changed.emit(get_builders_available(), builders_total)
	if AudioManager:
		AudioManager.play_building_place()
	if SaveManager:
		SaveManager.save_game()
	return true

func notify_builder_state_changed() -> void:
	builders_changed.emit(get_builders_available(), builders_total)

func recalculate_vault_capacity() -> void:
	var cap: int = BASE_GOLD_CAPACITY
	for b in placed_buildings:
		if is_instance_valid(b) and not b.is_ghost:
			cap += b.get_vault_capacity_bonus()
	max_gold_capacity = cap
	gold_cap_changed.emit(current_gold, max_gold_capacity)

func is_gold_vault_full() -> bool:
	return current_gold >= max_gold_capacity

func register_building(building: Building) -> void:
	if not building:
		return
	if building not in placed_buildings:
		placed_buildings.append(building)
		if not building.upgraded.is_connected(_on_building_upgraded):
			building.upgraded.connect(_on_building_upgraded)
		if not building.gold_collected.is_connected(_on_building_gold_collected):
			building.gold_collected.connect(_on_building_gold_collected)
		# During fine-grid reload, register nodes without advancing quests or
		# granting rewards until the complete restored set has been verified.
		if SaveManager and SaveManager._fine_grid_reload_pending:
			return
		recalculate_vault_capacity()
		_refresh_town_hall_and_quests()
		notify_builder_state_changed()
		buildings_updated.emit()

func unregister_building(building: Building) -> void:
	if not building:
		return
	placed_buildings.erase(building)
	# Removing the old scene during a fine-grid reload is not gameplay.
	if SaveManager and SaveManager._fine_grid_reload_pending:
		return
	recalculate_vault_capacity()
	_refresh_town_hall_and_quests()
	notify_builder_state_changed()
	buildings_updated.emit()

func notify_building_placed(building: Building) -> void:
	recalculate_vault_capacity()
	var active_count: int = 0
	for b in placed_buildings:
		if is_instance_valid(b) and not b.is_ghost and b.building_name != "CityPath":
			active_count += 1
	if AchievementManager:
		AchievementManager.record_stat_set("buildings_count", active_count)

	if building and building.building_name.to_lower().replace(" ", "") == "goldmine":
		_advance_quest_if_matching("place_gold_mine", 1)
	if building and building.building_name.to_lower().replace(" ", "") == "builderhut":
		builders_total += 1
		builders_changed.emit(get_builders_available(), builders_total)

	_refresh_town_hall_and_quests()
	buildings_updated.emit()
	if SaveManager:
		SaveManager.save_game()

func _on_tick() -> void:
	for building in placed_buildings:
		if is_instance_valid(building) and not building.is_ghost:
			building.accumulate_tick_income(gold_generation_multiplier)

func set_style_score(new_score: int) -> void:
	style_score = maxi(0, new_score)
	recalculate_gold_multiplier()

func recalculate_gold_multiplier() -> void:
	@warning_ignore("integer_division")
	var style_tiers: int = style_score / 10
	var style_bonus: float = float(style_tiers) * 0.05
	var ach_bonus: float = AchievementManager.get_permanent_gold_bonus_ratio() if AchievementManager else 0.0
	gold_generation_multiplier = 1.0 + style_bonus + ach_bonus
	style_score_changed.emit(style_score, gold_generation_multiplier)

func get_town_hall_level() -> int:
	var highest: int = 0
	for building in placed_buildings:
		if is_instance_valid(building) and not building.is_ghost:
			if building.building_name.to_lower().replace(" ", "") == "townhall":
				highest = maxi(highest, building.current_level)
	return highest if highest > 0 else 1

func has_placed_town_hall() -> bool:
	for building in placed_buildings:
		if is_instance_valid(building) and not building.is_ghost:
			if building.building_name.to_lower().replace(" ", "") == "townhall":
				return true
	return false

# --- CURRENCY TRANSACTIONS ---

func spend_gold(amount: int) -> bool:
	if amount <= 0:
		return true
	if current_gold >= amount:
		current_gold -= amount
		gold_changed.emit(current_gold)
		gold_cap_changed.emit(current_gold, max_gold_capacity)
		return true
	else:
		if AudioManager:
			AudioManager.play_sfx("error")
		purchase_failed.emit("Not enough Gold! Need %d Gold." % amount)
		return false

func add_gold(amount: int, enforce_vault_cap: bool = false) -> int:
	if amount <= 0:
		return 0
	var added: int = amount
	if enforce_vault_cap:
		var space: int = maxi(0, max_gold_capacity - current_gold)
		if space <= 0:
			if AudioManager:
				AudioManager.play_sfx("error")
			purchase_failed.emit("Gold Vault is FULL (%d / %d)! Build or upgrade a Gold Vault." % [current_gold, max_gold_capacity])
			return 0
		added = mini(amount, space)

	current_gold += added
	gold_changed.emit(current_gold)
	gold_cap_changed.emit(current_gold, max_gold_capacity)
	return added

func spend_gems(amount: int) -> bool:
	if amount <= 0:
		return true
	if premium_gems >= amount:
		premium_gems -= amount
		gems_changed.emit(premium_gems)
		return true
	else:
		if AudioManager:
			AudioManager.play_sfx("error")
		purchase_failed.emit("Not enough Gems! Need %d Gems." % amount)
		return false

func add_gems(amount: int) -> void:
	if amount <= 0:
		return
	premium_gems += amount
	gems_changed.emit(premium_gems)

# --- ARENA LEAGUES ---

func get_current_league() -> Dictionary:
	var leagues: Array = game_data.get("arena_leagues", [
		{"id": "bronze", "name": "Bronze League", "min_wins": 0, "gold_reward": 500, "gem_reward": 2, "enemy_level_range": [1, 3]},
		{"id": "silver", "name": "Silver League", "min_wins": 5, "gold_reward": 850, "gem_reward": 5, "enemy_level_range": [4, 8]},
		{"id": "gold", "name": "Gold League", "min_wins": 12, "gold_reward": 1400, "gem_reward": 10, "enemy_level_range": [9, 15]},
		{"id": "legendary", "name": "Legendary League", "min_wins": 25, "gold_reward": 2500, "gem_reward": 20, "enemy_level_range": [16, 25]}
	])
	var best: Dictionary = leagues[0]
	for lg in leagues:
		if lg is Dictionary and arena_wins >= int(lg.get("min_wins", 0)):
			best = lg
	return best

func record_arena_victory() -> Dictionary:
	arena_wins += 1
	var league: Dictionary = get_current_league()
	var g_reward: int = int(league.get("gold_reward", 500))
	var gem_reward: int = int(league.get("gem_reward", 2))

	add_gold(g_reward, false)
	add_gems(gem_reward)

	if AchievementManager:
		AchievementManager.record_stat_set("arena_wins", arena_wins)
	_advance_quest_if_matching("win_3_battles", 1)

	arena_league_changed.emit(arena_wins, league)
	if SaveManager:
		SaveManager.save_game()
	return {"gold": g_reward, "gems": gem_reward, "league_name": str(league.get("name", "Bronze League"))}

# --- QUEST CHAIN SYSTEM ---

func _on_building_gold_collected(amount: int) -> void:
	if AchievementManager:
		AchievementManager.record_stat_add("total_gold_collected", amount)
	_advance_quest_if_matching("collect_500_gold", amount)
	gold_collected_from_building.emit(amount)

func _on_building_upgraded(building: Building, new_level: int) -> void:
	recalculate_vault_capacity()
	notify_builder_state_changed()
	building_upgraded.emit(building, new_level)
	if building and building.building_name.to_lower().replace(" ", "") == "townhall":
		town_hall_level_changed.emit(get_town_hall_level())
		if str(current_quest.get("id", "")) == "upgrade_th" and not bool(current_quest.get("completed", false)):
			current_quest["progress"] = maxi(int(current_quest.get("progress", 0)), new_level)
			_evaluate_quest_completion()

	buildings_updated.emit()
	if SaveManager:
		SaveManager.save_game()

func _refresh_town_hall_and_quests() -> void:
	var th_lv: int = get_town_hall_level()
	town_hall_level_changed.emit(th_lv)

	var q_id: String = str(current_quest.get("id", ""))
	if not bool(current_quest.get("completed", false)):
		if q_id == "upgrade_th":
			var real_lv: int = th_lv if has_placed_town_hall() else 1
			if real_lv >= 2:
				current_quest["progress"] = real_lv
				_evaluate_quest_completion()
		elif q_id == "place_gold_mine":
			for b in placed_buildings:
				if is_instance_valid(b) and not b.is_ghost and b.building_name.to_lower().replace(" ", "") == "goldmine":
					current_quest["progress"] = 1
					_evaluate_quest_completion()
					break

func _advance_quest_if_matching(quest_id: String, delta: int) -> void:
	if bool(current_quest.get("completed", false)):
		return
	if str(current_quest.get("id", "")) == quest_id:
		current_quest["progress"] = int(current_quest.get("progress", 0)) + delta
		_evaluate_quest_completion()

func _evaluate_quest_completion() -> void:
	var prog: int = int(current_quest.get("progress", 0))
	var targ: int = int(current_quest.get("target", 1))
	quest_updated.emit(current_quest)

	if prog >= targ and not bool(current_quest.get("completed", false)):
		current_quest["completed"] = true
		var reward_gold: int = int(current_quest.get("reward", 500))
		var reward_gems: int = int(current_quest.get("gem_reward", 5))
		add_gold(reward_gold, false)
		add_gems(reward_gems)
		quest_completed.emit(current_quest.duplicate(), reward_gold)

		if _quest_index + 1 < _quest_chain.size():
			_quest_index += 1
			current_quest = _quest_chain[_quest_index].duplicate(true)
			_refresh_town_hall_and_quests()
			quest_updated.emit(current_quest)

# --- MUTANT LEVELING, FEEDING, MERGING (3->1) & SPLICING ---

## Apply battle rewards only to unique owned UIDs, never arena loaners. Caller
## guards replay and invokes once per result. Busy DNA remains untouched.
func award_mutant_battle_rewards(team_uids: Array, won: bool) -> Dictionary:
	if not SaveManager:
		return {"ok": false, "reason": "save_unavailable"}
	var busy: Dictionary = get_breeder_busy_uids()
	if not busy.get("ok", false):
		return busy
	var rolls := {}
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	if not won:
		for uid in team_uids:
			if uid is String and not uid.is_empty() and not rolls.has(uid):
				rolls[uid] = rng.randi_range(1, 10)
	var result: Dictionary = BreederBattleRewards.propose(owned_mutants, team_uids, busy.uids, won, rolls, MAX_MUTANT_LEVEL)
	if not result.get("ok", false):
		return result
	var previous: Array = owned_mutants
	owned_mutants = result.roster
	if not SaveManager.save_game():
		owned_mutants = previous
		return {"ok": false, "reason": "save_failed"}
	for uid in result.leveled:
		for mutant in owned_mutants:
			if mutant is Dictionary and mutant.get("uid") == uid:
				if AchievementManager:
					AchievementManager.record_stat_set("highest_mutant_level", int(mutant.level))
				mutant_leveled_up.emit(mutant, int(mutant.level))
				break
	mutants_inventory_changed.emit()
	return {"ok": true, "awarded": result.awarded, "dna_awarded": result.dna_awarded, "xp_awarded": result.xp_awarded, "primary_written": SaveManager._last_primary_write_ok}

func get_level_up_gold_cost(current_lvl: int) -> int:
	return 100 + (current_lvl * 45)

func get_mutant_level_up_gold_cost(current_lvl: int) -> int:
	return get_level_up_gold_cost(current_lvl)

func level_up_mutant_with_gold(inv_index: int) -> bool:
	if inv_index < 0 or inv_index >= owned_mutants.size():
		return false
	var m: Dictionary = owned_mutants[inv_index]
	var cur_lvl: int = int(m.get("level", 1))
	if cur_lvl >= MAX_MUTANT_LEVEL:
		purchase_failed.emit("%s is already at Max Level (%d)!" % [str(m.get("name", "Mutant")), MAX_MUTANT_LEVEL])
		return false

	var cost: int = get_level_up_gold_cost(cur_lvl)
	if not spend_gold(cost):
		return false

	_apply_mutant_level_gains(m, 1)
	mutants_inventory_changed.emit()
	if AudioManager:
		AudioManager.play_sfx("gold_collect")
	if SaveManager:
		SaveManager.save_game()
	return true

# Until a habitat assignment is removed explicitly, consuming its mutant
# would leave an orphaned UID. Check both live buildings and saved snapshots,
# since roster actions can happen while the world scene is absent.
func _mutant_referenced_by_habitat(mutant: Dictionary) -> bool:
	var uid: String = str(mutant.get("uid", ""))
	var records: Array = saved_buildings_snapshot.duplicate(true)
	for building in placed_buildings:
		if is_instance_valid(building) and not building.is_ghost and building.has_method("try_assign_mutant"):
			records.append(building.serialize_building())
	for record in records:
		if not record is Dictionary:
			continue
		if not record.has("habitat_id") and not record.has("habitat_slots") and not record.has("habitat_gene"):
			continue
		var slots: Variant = record.get("habitat_slots")
		# An unreadable record must not allow a possibly assigned mutant to be
		# destroyed. Do not auto-repair or discard it here.
		if uid.is_empty() or not slots is Array or slots.size() != 4:
			return true
		for slot in slots:
			if not slot is String or slot == uid:
				return true
	return false

# Inspect both the last saved world and live breeders: roster actions can be
# triggered when the world is absent, or while a building is being moved.
# Invalid state fails closed instead of allowing a parent to be destroyed.
func get_breeder_busy_uids() -> Dictionary:
	var live: Array = []
	for building in placed_buildings:
		if is_instance_valid(building) and not building.is_ghost and building.building_name.to_lower().replace(" ", "") == "breeder":
			live.append(building.serialize_building())
	var saved_result: Dictionary = BreederLocks.inspect(saved_buildings_snapshot)
	var live_result: Dictionary = BreederLocks.inspect(live)
	if not saved_result.ok or not live_result.ok:
		return {"ok": false, "reason": "invalid_breeder_state"}
	var busy: Dictionary = {}
	for uid in saved_result.uids:
		busy[uid] = true
	for uid in live_result.uids:
		busy[uid] = true
	return {"ok": true, "uids": busy.keys()}

func is_mutant_breeding(uid: String) -> bool:
	var state: Dictionary = get_breeder_busy_uids()
	if not state.ok:
		return true
	if uid.is_empty():
		return not state.uids.is_empty()
	return uid in state.uids

func feed_mutant(target_inv_index: int, fodder_inv_index: int) -> int:
	if target_inv_index == fodder_inv_index:
		purchase_failed.emit("Cannot feed a mutant to itself!")
		return 0
	if owned_mutants.size() <= 3:
		purchase_failed.emit("Keep at least 3 mutants for your Arena Team!")
		return 0
	if target_inv_index < 0 or target_inv_index >= owned_mutants.size() or fodder_inv_index < 0 or fodder_inv_index >= owned_mutants.size():
		return 0

	var target: Dictionary = owned_mutants[target_inv_index]
	var cur_lvl: int = int(target.get("level", 1))
	if cur_lvl >= MAX_MUTANT_LEVEL:
		purchase_failed.emit("%s is already Max Level!" % str(target.get("name", "Mutant")))
		return 0

	var fodder: Dictionary = owned_mutants[fodder_inv_index]
	if is_mutant_breeding(str(fodder.get("uid", ""))):
		purchase_failed.emit("A breeding mutant cannot be used as fodder.")
		return 0
	if _mutant_referenced_by_habitat(fodder):
		purchase_failed.emit("Remove this mutant from its habitat before using it as fodder.")
		return 0
	var fodder_tier: int = int(fodder.get("tier", 1))
	var fodder_lvl: int = int(fodder.get("level", 1))
	var xp_gain: int = (300 * fodder_tier) + (fodder_lvl * 80) # Massive XP boost (3+ levels on low levels!)

	var total_xp: int = int(target.get("xp", 0)) + xp_gain
	var levels_gained: int = 0
	while cur_lvl + levels_gained < MAX_MUTANT_LEVEL:
		var xp_needed: int = 100 * (cur_lvl + levels_gained)
		if total_xp >= xp_needed:
			total_xp -= xp_needed
			levels_gained += 1
		else:
			break

	target["xp"] = total_xp
	if levels_gained > 0:
		_apply_mutant_level_gains(target, levels_gained)

	owned_mutants.remove_at(fodder_inv_index)
	mutants_inventory_changed.emit()
	if AudioManager:
		AudioManager.play_combat_attack(true)
	if SaveManager:
		SaveManager.save_game()
	return levels_gained

func _apply_mutant_level_gains(m: Dictionary, levels: int) -> void:
	var new_lvl: int = mini(MAX_MUTANT_LEVEL, int(m.get("level", 1)) + levels)
	var actual_delta: int = new_lvl - int(m.get("level", 1))
	if actual_delta <= 0:
		return
	m["level"] = new_lvl
	m["hp"] = int(m.get("hp", 200)) + (16 * actual_delta)
	m["attack"] = int(m.get("attack", 30)) + (4 * actual_delta)
	m["defense"] = int(m.get("defense", 10)) + (1 * actual_delta)
	m["speed"] = int(m.get("speed", 50)) + (2 * actual_delta)

	if AchievementManager:
		AchievementManager.record_stat_set("highest_mutant_level", new_lvl)
	mutant_leveled_up.emit(m, new_lvl)

func find_mergeable_triplets() -> Dictionary:
	# Returns template_id -> Array[int] of inventory indices for Tier 1 mutants with count >= 3
	var groups: Dictionary = {}
	for i in range(owned_mutants.size()):
		var m: Dictionary = owned_mutants[i]
		if int(m.get("tier", 1)) != 1:
			continue
		var key: String = str(m.get("name", ""))
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(i)

	var valid: Dictionary = {}
	for key in groups.keys():
		if (groups[key] as Array).size() >= 3:
			valid[key] = groups[key]
	return valid

func sacrifice_merge_three_identical(mutant_name_key: String) -> Dictionary:
	var triplets: Dictionary = find_mergeable_triplets()
	if not triplets.has(mutant_name_key):
		purchase_failed.emit("Need 3 identical Tier 1 '%s' mutants to merge!" % mutant_name_key)
		return {}

	var indices: Array = triplets[mutant_name_key]
	var to_remove: Array[int] = [int(indices[0]), int(indices[1]), int(indices[2])]
	to_remove.sort()
	to_remove.reverse()
	for idx in to_remove:
		if is_mutant_breeding(str(owned_mutants[idx].get("uid", ""))):
			purchase_failed.emit("Breeding mutants cannot be merged.")
			return {}
		if _mutant_referenced_by_habitat(owned_mutants[idx]):
			purchase_failed.emit("Remove assigned mutants from their habitats before merging them.")
			return {}

	var sample_parent: Dictionary = owned_mutants[to_remove[0]].duplicate(true)
	for idx in to_remove:
		owned_mutants.remove_at(idx)

	# Generate 1 random Tier 2 hybrid from game_data splicing_rules
	var rules: Dictionary = game_data.get("splicing_rules", {})
	var hybrids_map: Dictionary = rules.get("hybrids", {})
	var recipe_keys: Array = hybrids_map.keys()
	var chosen_recipe: Dictionary = {
		"name": "Ascended Chimera",
		"family": "Hybrid",
		"element": str(sample_parent.get("element", "Pyro")),
		"bonus_mult": 1.42
	}
	if not recipe_keys.is_empty():
		var r_key: String = str(recipe_keys[randi() % recipe_keys.size()])
		chosen_recipe = hybrids_map[r_key]

	var rarities: Array[String] = ["Rare", "Epic", "Legendary"]
	var rolled_rarity: String = rarities[randi() % rarities.size()]

	_hybrid_counter += 1
	var merged_elem: String = str(chosen_recipe.get("element", sample_parent.get("element", "Pyro")))
	var merged: Dictionary = _create_mutant_instance({
		"id": "merged_t2_%03d" % _hybrid_counter,
		"name": str(chosen_recipe.get("name", "Ascended Chimera")),
		"sheet_prefix": str(chosen_recipe.get("sheet_prefix", sample_parent.get("sheet_prefix", sample_sheet_prefix_for_element(merged_elem)))),
		"family": str(chosen_recipe.get("family", "Hybrid")),
		"attack_type": str(sample_parent.get("attack_type", "Melee")),
		"tier": 2,
		"rarity": rolled_rarity,
		"level": maxi(1, int(sample_parent.get("level", 1))),
		"xp": 0,
		"hp": clampi(int(round(float(sample_parent.get("hp", 260)) * 1.42)), 220, 850),
		"attack": clampi(int(round(float(sample_parent.get("attack", 45)) * 1.42)), 30, 130),
		"defense": clampi(int(round(float(sample_parent.get("defense", 18)) * 1.38)), 10, 65),
		"speed": clampi(int(round(float(sample_parent.get("speed", 55)) * 1.18)), 18, 130),
		"element": merged_elem,
		"trait": str(sample_parent.get("trait", "Stoic"))
	})
	owned_mutants.append(merged)

	if AchievementManager:
		AchievementManager.record_stat_add("hybrids_created", 1)
	_advance_quest_if_matching("splice_tier2", 1)
	mutants_inventory_changed.emit()
	if AudioManager:
		AudioManager.play_sfx("victory")
	if SaveManager:
		SaveManager.save_game()
	return merged

func get_owned_mutants_by_tier(tier: int = 1) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for idx in range(owned_mutants.size()):
		var m: Dictionary = owned_mutants[idx]
		if int(m.get("tier", 1)) == tier:
			var entry: Dictionary = m.duplicate(true)
			entry["inventory_index"] = idx
			list.append(entry)
	return list

func get_all_owned_mutant_dicts() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for i in range(owned_mutants.size()):
		var m: Dictionary = owned_mutants[i].duplicate(true)
		m["inventory_index"] = i
		list.append(m)
	return list

func preview_hybrid_from_dicts(data_a: Dictionary, data_b: Dictionary) -> Dictionary:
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

	# Inherit higher rarity or upgrade Common+Common -> Rare
	var rarity_rank: Dictionary = {"Common": 0, "Rare": 1, "Epic": 2, "Legendary": 3}
	var rank_names: Array[String] = ["Common", "Rare", "Epic", "Legendary"]
	var r_idx: int = maxi(int(rarity_rank.get(str(data_a.get("rarity", "Common")), 0)), int(rarity_rank.get(str(data_b.get("rarity", "Common")), 0)))
	r_idx = mini(3, maxi(1, r_idx))

	var out_elem: String = str(recipe.get("element", elem_a))
	return {
		"name": str(recipe.get("name", "Tier 2 Hybrid")),
		"sheet_prefix": str(recipe.get("sheet_prefix", data_a.get("sheet_prefix", sample_sheet_prefix_for_element(out_elem)))),
		"family": str(recipe.get("family", "Hybrid")),
		"attack_type": str(data_a.get("attack_type", "Melee")),
		"tier": 2,
		"rarity": rank_names[r_idx],
		"level": maxi(int(data_a.get("level", 1)), int(data_b.get("level", 1))),
		"xp": 0,
		"hp": clampi(int(round(avg_hp * mult)), 140, 850),
		"attack": clampi(int(round(avg_atk * mult)), 18, 135),
		"defense": clampi(int(round(avg_def * mult)), 4, 65),
		"speed": clampi(int(round(avg_spd * 1.15)), 12, 135),
		"element": out_elem,
		"trait": str(data_a.get("trait", "Stoic")),
		"parents": [str(data_a.get("name", "")), str(data_b.get("name", ""))]
	}

static func sample_sheet_prefix_for_element(elem_str: String) -> String:
	match elem_str.to_lower():
		"pyro", "fire": return "MagmaGolem"
		"aqua", "water", "tide": return "Merfolk"
		"terra", "earth", "sylvan": return "AncientBehemoth"
		"umbra", "void", "shadow": return "RiftbornExecutioner"
		"mecha", "steel", "tech": return "AethertechArtillery"
		"prism", "crystal", "aether": return "CrystallineSovereign"
		_: return "MagmaGolem"

func preview_hybrid(inv_or_id_a: Variant, inv_or_id_b: Variant) -> Dictionary:
	var d_a: Dictionary = _resolve_mutant_dict(inv_or_id_a)
	var d_b: Dictionary = _resolve_mutant_dict(inv_or_id_b)
	return preview_hybrid_from_dicts(d_a, d_b)

func _resolve_mutant_dict(ref: Variant) -> Dictionary:
	if ref is Dictionary:
		return ref
	if ref is int:
		var idx: int = int(ref)
		if idx >= 0 and idx < owned_mutants.size():
			return owned_mutants[idx]
	var s: String = str(ref)
	for m in owned_mutants:
		if str(m.get("uid", "")) == s or str(m.get("id", "")) == s:
			return m
	return mutant_catalog.get(s, {})

func splice_mutants(inv_index_a: int, inv_index_b: int, splice_cost: int = 1000) -> Dictionary:
	if inv_index_a == inv_index_b:
		purchase_failed.emit("Select two distinct Tier 1 mutants to splice!")
		return {}
	if inv_index_a < 0 or inv_index_a >= owned_mutants.size() or inv_index_b < 0 or inv_index_b >= owned_mutants.size():
		purchase_failed.emit("Invalid mutant selection!")
		return {}

	if is_mutant_breeding(str(owned_mutants[inv_index_a].get("uid", ""))) or is_mutant_breeding(str(owned_mutants[inv_index_b].get("uid", ""))):
		purchase_failed.emit("Breeding mutants cannot be spliced.")
		return {}
	if _mutant_referenced_by_habitat(owned_mutants[inv_index_a]) or _mutant_referenced_by_habitat(owned_mutants[inv_index_b]):
		purchase_failed.emit("Remove assigned mutants from their habitats before splicing them.")
		return {}
	var preview: Dictionary = preview_hybrid_from_dicts(owned_mutants[inv_index_a], owned_mutants[inv_index_b])
	if preview.is_empty():
		return {}

	if not spend_gold(splice_cost):
		return {}

	var first_remove: int = maxi(inv_index_a, inv_index_b)
	var second_remove: int = mini(inv_index_a, inv_index_b)
	owned_mutants.remove_at(first_remove)
	owned_mutants.remove_at(second_remove)

	_hybrid_counter += 1
	preview["id"] = "hybrid_t2_%03d" % _hybrid_counter
	var inst: Dictionary = _create_mutant_instance(preview)
	owned_mutants.append(inst)

	if AchievementManager:
		AchievementManager.record_stat_add("hybrids_created", 1)
	_advance_quest_if_matching("splice_tier2", 1)
	mutants_inventory_changed.emit()
	if AudioManager:
		AudioManager.play_sfx("victory")
	if SaveManager:
		SaveManager.save_game()
	return inst

# --- TASK 4: FACTION TOWN HALL SYSTEM ---

const FACTION_OPTIONS: Array[String] = ["Pyro", "Tide", "Sylvan", "Aether", "Umbra", "Mecha", "Prism"]

static func get_faction_color(faction_name: String) -> Color:
	match faction_name.to_lower():
		"pyro", "fire", "pyroclast":
			return Color(1.0, 0.42, 0.35, 1.0) # Red/Crimson
		"tide", "aqua", "water", "tideborn":
			return Color(0.38, 0.76, 1.0, 1.0) # Ocean Blue
		"sylvan", "terra", "earth":
			return Color(0.45, 0.96, 0.52, 1.0) # Emerald Green
		"aether", "aetherian":
			return Color(1.0, 0.88, 0.46, 1.0) # Radiant Gold
		"umbra", "umbral":
			return Color(0.76, 0.46, 1.0, 1.0) # Shadow Violet
		"mecha", "mechatron":
			return Color(0.45, 0.94, 0.96, 1.0) # Cyber Cyan
		"prism", "prismatic":
			return Color(1.0, 0.54, 0.88, 1.0) # Prismatic Rose
		_:
			return Color.WHITE

func set_selected_faction(new_faction: String) -> void:
	selected_faction = new_faction
	faction_changed.emit(selected_faction)
	for b in placed_buildings:
		if is_instance_valid(b) and b.has_method("refresh_faction_tint"):
			b.refresh_faction_tint()
	if SaveManager:
		SaveManager.save_game()

func cycle_selected_faction() -> String:
	var idx: int = FACTION_OPTIONS.find(selected_faction)
	var next_idx: int = (idx + 1) % FACTION_OPTIONS.size()
	set_selected_faction(FACTION_OPTIONS[next_idx])
	return selected_faction

func has_placed_building_type(normalized_name: String) -> bool:
	var target: String = normalized_name.to_lower().replace(" ", "")
	for b in placed_buildings:
		if is_instance_valid(b) and not b.is_ghost:
			if b.building_name.to_lower().replace(" ", "") == target:
				return true
	return false

# --- TASK 16: INVENTORY SYSTEM ---

const INVENTORY_CATALOG: Dictionary = {
	"speed_potion": {
		"name": "Chrono Speed Potion",
		"title": "Chrono Speed Potion",
		"desc": "Instantly finishes all active building upgrades on your Sanctuary!"
	},
	"gold_booster": {
		"name": "Royal Gold Booster",
		"title": "Royal Gold Booster",
		"desc": "Instantly grants +750 Gold into your Sanctuary treasury!"
	},
	"instant_builder": {
		"name": "Chrono Speed Potion",
		"title": "Chrono Speed Potion",
		"desc": "Instantly finishes all active building upgrades on your Sanctuary!"
	},
	"xp_tome": {
		"name": "Mutant Resonance Tome",
		"title": "Mutant Resonance Tome",
		"desc": "Levels up your strongest Mutant by +1 Level for free!"
	},
	"gem_pouch": {
		"name": "Arcane Gem Pouch",
		"title": "Arcane Gem Pouch",
		"desc": "Cracks open for +8 Premium Sanctuary Gems!"
	}
}
const INVENTORY_ITEM_META: Dictionary = INVENTORY_CATALOG

## Count of a consumable currently held, used by the shop's stock readout.
func get_inventory_count(item_id: String) -> int:
	return int(inventory.get(item_id, 0))


## Buy a larva for later use in the inventory/breeder. The stable item key
## retains the catalog identity across saves without creating a roster mutant.
func purchase_mutant_larva(mutant_id: String, gem_cost: int) -> Dictionary:
	var shop = preload("res://Scripts/UI/ShopData.gd")
	var template: Dictionary = mutant_catalog.get(mutant_id, {})
	var offered := false
	for card in shop.MUTANT_CARDS:
		if card.get("id") == mutant_id and card.get("rarity") == template.get("rarity") and shop.larva_price(str(card.get("rarity"))) == gem_cost:
			offered = true
			break
	if not offered or template.is_empty() or gem_cost <= 0 or premium_gems < gem_cost or not SaveManager:
		return {"ok": false, "reason": "unavailable_or_insufficient_gems"}
	var item_id: String = "larva:" + mutant_id
	var count: Variant = inventory.get(item_id, 0)
	if not count is int and not count is float:
		return {"ok": false, "reason": "invalid_inventory"}
	var amount: float = float(count)
	if not is_finite(amount) or amount < 0 or amount != floor(amount) or amount >= 1000000000000:
		return {"ok": false, "reason": "invalid_inventory"}
	var previous: Dictionary = inventory.duplicate(true)
	var previous_gems: int = premium_gems
	premium_gems -= gem_cost
	inventory[item_id] = int(amount) + 1
	if not SaveManager.save_game():
		inventory = previous
		premium_gems = previous_gems
		return {"ok": false, "reason": "save_failed"}
	gems_changed.emit(premium_gems)
	inventory_changed.emit()
	return {"ok": true, "item_id": item_id, "primary_written": SaveManager._last_primary_write_ok}


func add_inventory_item(item_id: String, count: int = 1) -> void:
	if count <= 0:
		return
	inventory[item_id] = int(inventory.get(item_id, 0)) + count
	inventory_changed.emit()
	if SaveManager:
		SaveManager.save_game()

# Called only after placement is validated. The placement notification saves
# the consumed item and placed building together; cancellation consumes nothing.
func consume_stored_building(item_id: String) -> bool:
	if not item_id.begins_with("building:"):
		return false
	var count: int = int(inventory.get(item_id, 0))
	if count <= 0:
		return false
	if count == 1:
		inventory.erase(item_id)
	else:
		inventory[item_id] = count - 1
	inventory_changed.emit()
	return true

# Called only after a previously stored starter Town Hall is placed. The
# placement notification immediately persists both the building and inventory.
func consume_stored_town_hall() -> void:
	var item_id: String = "building:TownHall"
	var count: int = int(inventory.get(item_id, 0))
	if count <= 0:
		return
	if count == 1:
		inventory.erase(item_id)
	else:
		inventory[item_id] = count - 1
	inventory_changed.emit()

# Dedicated UID-targeted path; legacy generic item use must not consume these.
# Saves are best effort and use the existing non-atomic primary/backup system.
## Price is checked against the shop catalog, not trusted from the caller.
func purchase_breed_dna_item(item_id: String, price: int) -> Dictionary:
	var offers: Array = preload("res://Scripts/UI/ShopData.gd").BOOSTER_CARDS
	var known := false
	for offer in offers:
		if offer.get("item") == item_id and int(offer.get("gems", -1)) == price and item_id.begins_with("breed_dna_"):
			known = true
			break
	if not known or price <= 0 or premium_gems < price or not SaveManager:
		return {"ok": false, "reason": "unavailable_or_insufficient_gems"}
	var count: Variant = inventory.get(item_id, 0)
	if not count is int and not count is float:
		return {"ok": false, "reason": "invalid_inventory"}
	var numeric_count: float = float(count)
	if not is_finite(numeric_count) or numeric_count < 0 or numeric_count != floor(numeric_count) or numeric_count >= 1000000000:
		return {"ok": false, "reason": "invalid_inventory"}
	var previous: Dictionary = inventory.duplicate(true)
	var previous_gems: int = premium_gems
	premium_gems -= price
	inventory[item_id] = int(numeric_count) + 1
	if not SaveManager.save_game():
		inventory = previous
		premium_gems = previous_gems
		return {"ok": false, "reason": "save_failed"}
	gems_changed.emit(premium_gems)
	inventory_changed.emit()
	return {"ok": true, "primary_written": SaveManager._last_primary_write_ok}

func use_breed_dna_item(uid: String, item_id: String) -> Dictionary:
	if not SaveManager or SaveManager._island_transition_in_progress:
		return {"ok": false, "reason": "save_unavailable"}
	var busy: Dictionary = get_breeder_busy_uids()
	if not busy.ok:
		return busy
	var result: Dictionary = BreedDnaItemTransaction.apply(owned_mutants, inventory, uid, item_id, busy.uids)
	if not result.ok:
		return result
	var previous_roster: Array = owned_mutants.duplicate(true)
	var previous_inventory: Dictionary = inventory.duplicate(true)
	owned_mutants = result.roster
	inventory = result.inventory
	if not SaveManager.save_game():
		owned_mutants = previous_roster
		inventory = previous_inventory
		sync_placed_buildings_snapshot()
		return {"ok": false, "reason": "save_failed"}
	mutants_inventory_changed.emit()
	inventory_changed.emit()
	return {"ok": true, "dna": result.dna, "primary_written": SaveManager._last_primary_write_ok}

func use_inventory_item(item_id: String) -> String:
	# Buildings and larvae require dedicated placement/breeder flows. Never let
	# the legacy unknown-item fallback consume them before those flows exist.
	if item_id.begins_with("breed_dna_"):
		purchase_failed.emit("Choose a mutant in Inventory to use Breed DNA.")
		return ""
	if item_id.begins_with("building:") or item_id.begins_with("larva:"):
		purchase_failed.emit("This item will be usable from the future inventory interface.")
		return ""
	var cur: int = int(inventory.get(item_id, 0))
	if cur <= 0:
		purchase_failed.emit("No %s left in Inventory!" % item_id)
		return ""

	var effect_msg: String = ""
	match item_id:
		"speed_potion":
			var rushed: int = 0
			for b in placed_buildings:
				if is_instance_valid(b) and not b.is_ghost and b.is_upgrading:
					b.upgrade_time_remaining = 0.01
					rushed += 1
			if rushed == 0:
				add_gold(300, false)
				effect_msg = "No active upgrades — converted Speed Potion into +300 Gold!"
			else:
				effect_msg = "Finished %d building upgrade(s) instantly!" % rushed
		"gold_booster":
			add_gold(750, false)
			effect_msg = "Used Gold Booster: +750 Gold!"
		"xp_tome":
			if owned_mutants.is_empty():
				return ""
			_apply_mutant_level_gains(owned_mutants[0], 1)
			mutants_inventory_changed.emit()
			effect_msg = "Leveled up %s to Lv.%d!" % [str(owned_mutants[0].get("name", "Mutant")), int(owned_mutants[0].get("level", 1))]
		"gem_pouch":
			add_gems(8)
			effect_msg = "Opened Arcane Gem Pouch: +8 Gems!"
		_:
			add_gold(250, false)
			effect_msg = "Used %s (+250 Gold)!" % item_id

	inventory[item_id] = cur - 1
	inventory_changed.emit()
	if SaveManager:
		SaveManager.save_game()
	return effect_msg

# --- TASK 13: DAILY SHOP REFRESH (24-Hour Discounted Gem Offer) ---

func _ensure_daily_deal_fresh() -> void:
	var now_unix: int = int(Time.get_unix_time_from_system())
	var expires_at: int = int(daily_deal_state.get("expires_unix", 0))
	if daily_deal_state.is_empty() or now_unix >= expires_at:
		_roll_new_daily_deal(now_unix)

func _roll_new_daily_deal(now_unix: int) -> void:
	@warning_ignore("integer_division")
	var day_bucket: int = now_unix / 86400
	var rng := RandomNumberGenerator.new()
	rng.seed = day_bucket * 2654435761
	var is_egg: bool = (rng.randf() < 0.65)
	var eligible: Array = _legacy_mutant_ids()
	if is_egg and not eligible.is_empty():
		var keys: Array = eligible
		var pick_id: String = str(keys[rng.randi_range(0, keys.size() - 1)])
		var tpl: Dictionary = mutant_catalog[pick_id]
		var gem_price: int = 12 if str(tpl.get("rarity", "Common")) in ["Common", "Rare"] else 22
		daily_deal_state = {
			"type": "mutant_egg",
			"mutant_id": pick_id,
			"title": "Daily Mutant Egg: %s [%s]" % [str(tpl.get("name", "Mystery Mutant")), str(tpl.get("rarity", "Rare"))],
			"desc": "A guaranteed %s larva (%s • %s) goes to your Inventory for incubation." % [
				str(tpl.get("name", "Mutant")),
				str(tpl.get("family", "Pyroclast")),
				str(tpl.get("element", "Pyro"))
			],
			"original_gems": gem_price * 2,
			"gem_cost": gem_price,
			"purchased": false,
			"expires_unix": (day_bucket + 1) * 86400
		}
	else:
		var decos: Array[Dictionary] = [
			{"scene": "CrystalFont", "title": "Daily Decor Deal: Crystal Fountain (+30 Style)", "gem_cost": 9, "orig": 20},
			{"scene": "ImperialStatue", "title": "Daily Decor Deal: Imperial Statue (+20 Style)", "gem_cost": 6, "orig": 15}
		]
		var chosen: Dictionary = decos[rng.randi_range(0, decos.size() - 1)]
		daily_deal_state = {
			"type": "decoration",
			"scene": str(chosen["scene"]),
			"title": str(chosen["title"]),
			"desc": "50%+ OFF Sanctuary Style Decoration + Bonus Gold Booster!",
			"original_gems": int(chosen["orig"]),
			"gem_cost": int(chosen["gem_cost"]),
			"purchased": false,
			"expires_unix": (day_bucket + 1) * 86400
		}
	daily_deal_updated.emit()

func get_daily_deal() -> Dictionary:
	_ensure_daily_deal_fresh()
	if str(daily_deal_state.get("type", "")) == "mutant_egg":
		var template: Dictionary = mutant_catalog.get(str(daily_deal_state.get("mutant_id", "")), {})
		if not template.is_empty():
			daily_deal_state["desc"] = "A guaranteed %s larva (%s • %s) goes to your Inventory for incubation." % [str(template.get("name", "Mutant")), str(template.get("family", "Pyroclast")), str(template.get("element", "Pyro"))]
	return daily_deal_state

func get_current_daily_deal() -> Dictionary:
	return get_daily_deal()

func get_daily_deal_seconds_remaining() -> int:
	_ensure_daily_deal_fresh()
	var now_unix: int = int(Time.get_unix_time_from_system())
	var expires_at: int = int(daily_deal_state.get("expires_unix", now_unix + 86400))
	return maxi(0, expires_at - now_unix)

const TOWN_HALL_LIMITS_BY_LEVEL: Dictionary = {
	1: {
		"townhall": 1,
		"goldmine": 2,
		"goldvault": 1,
		"marketplace": 1,
		"manawell": 1,
		"lavadragonlair": 1,
		"coralreeftemple": 1,
		"lushforest": 1,
		"aviary": 0,
		"dnasplicer": 0,
		"militarybarracks": 1,
		"blacksmith": 0,
		"defensetower": 1,
		"builderhut": 2,
		"imperialstatue": 2,
		"crystalfont": 1
	},
	2: {
		"townhall": 1,
		"goldmine": 4,
		"goldvault": 2,
		"marketplace": 2,
		"manawell": 2,
		"lavadragonlair": 2,
		"coralreeftemple": 2,
		"lushforest": 2,
		"aviary": 1,
		"dnasplicer": 1,
		"militarybarracks": 2,
		"blacksmith": 1,
		"defensetower": 2,
		"builderhut": 3,
		"imperialstatue": 4,
		"crystalfont": 2
	},
	3: {
		"townhall": 1,
		"goldmine": 6,
		"goldvault": 3,
		"marketplace": 3,
		"manawell": 3,
		"lavadragonlair": 3,
		"coralreeftemple": 3,
		"lushforest": 3,
		"aviary": 2,
		"dnasplicer": 2,
		"militarybarracks": 3,
		"blacksmith": 2,
		"defensetower": 4,
		"builderhut": 4,
		"imperialstatue": 6,
		"crystalfont": 4
	}
}

func get_max_building_count_for_th(normalized_name: String, th_level: int = -1) -> int:
	var key: String = normalized_name.to_lower().replace(" ", "")
	if key == "townhall":
		return 1
	var eff_th: int = clampi(th_level if th_level > 0 else get_town_hall_level(), 1, 3)
	var table: Dictionary = TOWN_HALL_LIMITS_BY_LEVEL.get(eff_th, TOWN_HALL_LIMITS_BY_LEVEL[3])
	return int(table.get(key, 4))

# Store construction limits are distinct from the legacy 3-level table used
# by older content. Every gene and purchased tier shares one habitat pool.
func get_shop_building_limit(scene_name: String, th_level: int = -1) -> int:
	var level: int = th_level if th_level > 0 else get_town_hall_level()
	return BuildingPurchaseLimits.limit(scene_name, level)

func get_shop_building_count(scene_name: String) -> int:
	if not BuildingPurchaseLimits.is_habitat(scene_name):
		return get_building_count_by_type(scene_name)
	var count: int = 0
	for building in placed_buildings:
		if is_instance_valid(building) and not building.is_ghost and BuildingPurchaseLimits.is_habitat(building.building_name):
			count += 1
	return count

# Includes stored instances in ownership caps without changing the existing
# placed-only helper used by upgrade and unlock logic.
func get_shop_owned_building_count(scene_name: String) -> int:
	var count: int = get_shop_building_count(scene_name)
	if not stored_buildings is Array:
		return 1000000000 # Fail closed; preserve malformed saved data.
	var habitat: bool = BuildingPurchaseLimits.is_habitat(scene_name)
	for entry in stored_buildings:
		if not entry is Dictionary or not entry.get("building") is Dictionary or not entry.get("storage_id") is String:
			return 1000000000
		var record: Dictionary = entry.building
		if not record.get("building_name") is String:
			return 1000000000
		var name: String = record.building_name
		if (habitat and BuildingPurchaseLimits.is_habitat(name)) or (not habitat and BuildingPurchaseLimits.key(name) == BuildingPurchaseLimits.key(scene_name)):
			count += 1
	return count

func get_required_th_for_building(normalized_name: String) -> int:
	var key: String = normalized_name.to_lower().replace(" ", "")
	for lv in [1, 2, 3]:
		var table: Dictionary = TOWN_HALL_LIMITS_BY_LEVEL[lv]
		if int(table.get(key, 1)) > 0:
			return lv
	return 1

func get_building_count_by_type(normalized_name: String) -> int:
	var target: String = normalized_name.to_lower().replace(" ", "")
	var cnt: int = 0
	for b in placed_buildings:
		if is_instance_valid(b) and not b.is_ghost:
			if b.building_name.to_lower().replace(" ", "") == target:
				cnt += 1
	return cnt

func purchase_daily_deal() -> Dictionary:
	_ensure_daily_deal_fresh()
	if bool(daily_deal_state.get("purchased", false)):
		purchase_failed.emit("Today's Daily Deal was already claimed! Check back after refresh.")
		return {"ok": false}
	var cost: int = int(daily_deal_state.get("gem_cost", 10))
	if str(daily_deal_state.get("type", "")) == "mutant_egg":
		return _purchase_daily_larva(cost)
	# A decoration offer grants a stored level-one building item plus the
	# advertised booster. Stage everything and roll it back if saving fails.
	var proposal: Dictionary = preload("res://Scripts/World/DailyDealRules.gd").propose(daily_deal_state, premium_gems, inventory)
	if not proposal.get("ok", false) or not SaveManager:
		purchase_failed.emit("Daily offer unavailable: %s" % str(proposal.get("reason", "save_unavailable")))
		return {"ok": false, "reason": str(proposal.get("reason", "save_unavailable"))}
	var previous_inventory: Dictionary = inventory
	var previous_deal: Dictionary = daily_deal_state
	var previous_gems: int = premium_gems
	premium_gems = int(proposal.gems)
	inventory = proposal.inventory
	daily_deal_state = proposal.deal
	if not SaveManager.save_game():
		premium_gems = previous_gems
		inventory = previous_inventory
		daily_deal_state = previous_deal
		purchase_failed.emit("Daily offer could not be saved. No gems were charged.")
		return {"ok": false, "reason": "save_failed"}
	gems_changed.emit(premium_gems)
	inventory_changed.emit()
	daily_deal_updated.emit()
	var result: Dictionary = daily_deal_state.duplicate(true)
	result["ok"] = true
	result["item_id"] = proposal.item_id
	result["primary_written"] = SaveManager._last_primary_write_ok
	return result

## A daily egg is stored as a larva, not silently hatched into the roster.
## Commit gems, item count and deal state in the same save revision.
func _purchase_daily_larva(cost: int) -> Dictionary:
	var m_id := str(daily_deal_state.get("mutant_id", ""))
	var item_id := "larva:" + m_id
	var count: Variant = inventory.get(item_id, 0)
	if not SaveManager or cost <= 0 or premium_gems < cost or not mutant_catalog.has(m_id) or not mutant_catalog[m_id] is Dictionary or not (count is int or count is float):
		purchase_failed.emit("Daily larva is unavailable or you do not have enough gems.")
		return {"ok": false, "reason": "unavailable"}
	var numeric := float(count)
	if not is_finite(numeric) or numeric < 0 or numeric >= 1000000000000 or numeric != floor(numeric):
		return {"ok": false, "reason": "invalid_inventory"}
	var previous_inventory := inventory.duplicate(true)
	var previous_deal := daily_deal_state.duplicate(true)
	var previous_gems := premium_gems
	premium_gems -= cost
	inventory[item_id] = int(numeric) + 1
	daily_deal_state["purchased"] = true
	if not SaveManager.save_game():
		premium_gems = previous_gems
		inventory = previous_inventory
		daily_deal_state = previous_deal
		purchase_failed.emit("Daily larva could not be saved. No gems were charged.")
		return {"ok": false, "reason": "save_failed"}
	gems_changed.emit(premium_gems)
	inventory_changed.emit()
	daily_deal_updated.emit()
	var result := daily_deal_state.duplicate(true)
	result["ok"] = true
	result["item_id"] = item_id
	result["primary_written"] = SaveManager._last_primary_write_ok
	return result

# --- TASK 15: NOTIFICATION MAILBOX SYSTEM ---

func _on_achievement_unlocked_mail(ach: Dictionary) -> void:
	mailbox_messages.append({
		"id": "ach_%s_%d" % [str(ach.get("id", "trophy")), mailbox_messages.size()],
		"title": "Achievement Tribute: %s" % str(ach.get("title", "Sanctuary Trophy")),
		"gold": 300,
		"gems": 3,
		"claimed": false
	})
	mailbox_updated.emit()

func has_unclaimed_mail_or_rewards() -> bool:
	if not pending_daily_reward.is_empty():
		return true
	for msg in mailbox_messages:
		if msg is Dictionary and not bool(msg.get("claimed", false)):
			return true
	return false

func claim_all_mailbox_rewards() -> Dictionary:
	var total_gold: int = 0
	var total_gems: int = 0
	var claimed_count: int = 0

	if not pending_daily_reward.is_empty():
		var dl: Dictionary = claim_daily_login()
		total_gold += int(dl.get("gold", 0))
		total_gems += int(dl.get("gems", 0))
		claimed_count += 1

	for msg in mailbox_messages:
		if msg is Dictionary and not bool(msg.get("claimed", false)):
			msg["claimed"] = true
			var g: int = int(msg.get("gold", 0))
			var gm: int = int(msg.get("gems", 0))
			total_gold += g
			total_gems += gm
			add_gold(g, false)
			add_gems(gm)
			claimed_count += 1

	if claimed_count > 0:
		mailbox_updated.emit()
		if SaveManager:
			SaveManager.save_game()
	return {"count": claimed_count, "claimed_count": claimed_count, "gold": total_gold, "gems": total_gems}

func get_mutant_lore(mutant_dict: Dictionary) -> String:
	if mutant_dict.has("lore") and str(mutant_dict["lore"]).strip_edges() != "":
		return str(mutant_dict["lore"])
	var tpl_id: String = str(mutant_dict.get("template_id", mutant_dict.get("id", "")))
	if mutant_catalog.has(tpl_id) and (mutant_catalog[tpl_id] as Dictionary).has("lore"):
		return str((mutant_catalog[tpl_id] as Dictionary)["lore"])
	return "A %s %s gladiator channeling pure %s energy inside the Nemsis Sanctuary." % [
		str(mutant_dict.get("rarity", "Rare")),
		str(mutant_dict.get("family", "Hybrid")),
		str(mutant_dict.get("element", "Arcane"))
	]
