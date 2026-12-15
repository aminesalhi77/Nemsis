extends Node
## Campaign attempt coordinator. Caller owns this node and may discard it at
## any time; exiting the tree or retreating must never be interpreted as victory.
signal attempt_finished(won: bool, level: int, team_uids: Array, reason: String)
signal wave_started(level: int, number: int, total: int)
const Catalog = preload("res://Scripts/Campaign/ArenaICatalog.gd")
const Encounter = preload("res://Scripts/Campaign/ArenaIEncounter.gd")
const WaveRun = preload("res://Scripts/Campaign/ArenaIWaveRun.gd")
const Rewards = preload("res://Scripts/Campaign/ArenaIRewards.gd")
const Combat = preload("res://Scenes/combat_scene.tscn")

var _level: Dictionary = {}
var _squad: Array[Dictionary] = []
var _uids: Array = []
var _carried: Array[CharacterStats] = []
var _waves = WaveRun.new()
var _index := 0
var _state := "idle"
var _active_scene: Node
var _won := false
var _claimed := false
var _claim_in_flight := false

## The passed progress is checked against current saved game state; it is a
## level gate, never evidence of a victory.
func begin(level_number: int, highest_cleared: int, squad: Array[Dictionary], mutant_catalog: Dictionary) -> Dictionary:
	if not is_inside_tree() or _state != "idle" or highest_cleared < 0 or highest_cleared > 100 or level_number < 1 or level_number > mini(100, highest_cleared + 1):
		return {"ok": false, "reason": "invalid_start"}
	var progress: Dictionary = GameManager.get_arena_i_progress()
	if not progress.get("ok", false) or int(progress.highest_cleared) != highest_cleared:
		return {"ok": false, "reason": "invalid_campaign_progress"}
	mutant_catalog = GameManager.mutant_catalog
	var loaded := Catalog.load_catalog(mutant_catalog)
	if not loaded.get("ok", false):
		return loaded
	if squad.is_empty() or squad.size() > 3:
		return {"ok": false, "reason": "invalid_squad"}
	var busy: Dictionary = GameManager.get_breeder_busy_uids()
	if not busy.get("ok", false) or not busy.get("uids") is Array:
		return {"ok": false, "reason": "busy_state_unavailable"}
	var ids := {}
	var verified: Array[Dictionary] = []
	for member in squad:
		var uid: Variant = member.get("uid")
		if not uid is String or uid.is_empty() or ids.has(uid) or uid in busy.uids:
			return {"ok": false, "reason": "invalid_squad"}
		var matches := 0
		var owned: Dictionary = {}
		for candidate in GameManager.owned_mutants:
			if candidate is Dictionary and candidate.get("uid") == uid:
				matches += 1
				owned = candidate
		if matches != 1 or ArenaSquad.is_retired(owned):
			return {"ok": false, "reason": "invalid_squad"}
		ids[uid] = true
		verified.append(owned.duplicate(true))
	# Validate the whole encounter before instantiating any combat scene.
	var chosen: Dictionary = loaded.data.levels[level_number - 1].duplicate(true)
	for i in range(chosen.waves.size()):
		var draft := Encounter.build(chosen, i, mutant_catalog)
		if not draft.get("ok", false):
			return draft
	_level = chosen
	_squad = verified
	_uids = ids.keys()
	_catalog = mutant_catalog.duplicate(true)
	_state = "running"
	_launch_wave.call_deferred()
	return {"ok": true}

var _catalog: Dictionary = {}

func _launch_wave() -> void:
	if not is_inside_tree() or _state != "running" or is_instance_valid(_active_scene):
		return
	var draft := Encounter.build(_level, _index, _catalog)
	if not draft.get("ok", false):
		_finish(false, str(draft.get("reason", "invalid_wave")))
		return
	var scene: Node = Combat.instantiate()
	if not scene.has_method("configure_campaign_wave") or not bool(scene.call("configure_campaign_wave", _squad, draft.enemies, _carried)):
		scene.free()
		_finish(false, "combat_setup_failed")
		return
	_active_scene = scene
	scene.connect("campaign_wave_finished", _on_wave_finished.bind(scene, _index))
	add_child(scene)
	wave_started.emit(int(_level.level), _index + 1, _level.waves.size())

func _on_wave_finished(won: bool, team: Array[CharacterStats], source: Node, wave_index: int) -> void:
	if _state != "running" or source != _active_scene or wave_index != _index:
		return
	if team.size() != _squad.size():
		_finish(false, "invalid_team")
		return
	# Lock out duplicate signals before retiring the wave scene. Any failure
	# below aborts the attempt without granting anything.
	_state = "transitioning"
	var health := {}
	var initial := {}
	for i in range(team.size()):
		var fighter := team[i]
		if not fighter:
			_finish(false, "invalid_team")
			return
		var uid := str(_squad[i].uid)
		health[uid] = fighter.current_health
		initial[uid] = {"hp": fighter.max_health, "max_hp": fighter.max_health}
	if _index == 0:
		var started: Dictionary = _waves.begin(_level.waves, initial)
		if not started.get("ok", false):
			_finish(false, str(started.get("reason", "invalid_team")))
			return
	var result: Dictionary = _waves.finish_wave(_index, won, health)
	if not result.get("ok", false):
		_finish(false, str(result.get("reason", "invalid_result")))
		return
	_carried = team.duplicate()
	_active_scene = null
	source.queue_free()
	match str(result.get("state", "")):
		"next_wave":
			_index += 1
			_state = "running"
			_launch_wave.call_deferred()
		"victory": _finish(true, "victory")
		"defeated": _finish(false, "defeated")
		_: _finish(false, "invalid_result")

func _finish(won: bool, reason: String) -> void:
	if _state == "finished":
		return
	_state = "finished"
	_won = won and reason == "victory"
	if is_instance_valid(_active_scene):
		_active_scene.queue_free()
		_active_scene = null
	attempt_finished.emit(won, int(_level.get("level", 0)), _uids.duplicate(), reason)

## A victory can be committed once, and only after the last wave ended. No
## await or intermediate save: gold, roster, inventory and progress share one
## SaveManager revision. A staged-copy failure restores all in-memory values.
## When one new valid copy exists SaveManager reports success, even if its
## mirror failed; rollback in that case would duplicate the reward on restart.
func claim_victory() -> Dictionary:
	if _state != "finished" or not _won or _claimed or _claim_in_flight or not SaveManager:
		return {"ok": false, "reason": "not_claimable"}
	_claim_in_flight = true
	var progress: Dictionary = GameManager.get_arena_i_progress()
	if not progress.get("ok", false):
		_claim_in_flight = false
		return progress
	var proposal: Dictionary = Rewards.propose(_level, int(progress.highest_cleared), GameManager.current_gold, GameManager.inventory, GameManager.owned_mutants, _uids, GameManager.mutant_catalog, GameManager.MAX_MUTANT_LEVEL)
	if not proposal.get("ok", false):
		_claim_in_flight = false
		return proposal
	var old_gold: int = GameManager.current_gold
	var old_progress: Variant = GameManager.arena_i_highest_cleared
	var old_inventory: Dictionary = GameManager.inventory
	var old_roster: Array = GameManager.owned_mutants
	# Only report actual staged XP gains, not nominal rewards at the cap.
	var xp_awarded: bool = _squad_gained_xp(old_roster, proposal.roster, _uids)
	GameManager.current_gold = proposal.gold
	GameManager.arena_i_highest_cleared = proposal.highest_cleared
	GameManager.inventory = proposal.inventory
	GameManager.owned_mutants = proposal.roster
	if not SaveManager.save_game():
		GameManager.current_gold = old_gold
		GameManager.arena_i_highest_cleared = old_progress
		GameManager.inventory = old_inventory
		GameManager.owned_mutants = old_roster
		_claim_in_flight = false
		return {"ok": false, "reason": "save_failed"}
	_claimed = true
	_claim_in_flight = false
	GameManager.gold_changed.emit(GameManager.current_gold)
	GameManager.gold_cap_changed.emit(GameManager.current_gold, GameManager.max_gold_capacity)
	GameManager.inventory_changed.emit()
	GameManager.mutants_inventory_changed.emit()
	GameManager.arena_i_progress_changed.emit(int(proposal.highest_cleared))
	for uid in proposal.leveled:
		for mutant in GameManager.owned_mutants:
			if mutant is Dictionary and mutant.get("uid") == uid:
				GameManager.mutant_leveled_up.emit(mutant, int(mutant.level))
				break
	var reward_key := "repeat_rewards" if proposal.already_cleared else "first_clear_rewards"
	return {"ok": true, "already_cleared": proposal.already_cleared, "gold": GameManager.current_gold - old_gold, "rewards": _level[reward_key].duplicate(true), "primary_written": SaveManager._last_primary_write_ok, "xp_awarded": xp_awarded, "boss_victory": bool(_level.get("boss", false))}

# Pure comparison of validated staged results, including level-ups where the
# XP remainder decreases. Unselected mutants do not make the cue appear.
static func _squad_gained_xp(before_roster: Array, after_roster: Array, uids: Array) -> bool:
	for before in before_roster:
		if not before is Dictionary or before.get("uid") not in uids:
			continue
		for after in after_roster:
			if after is Dictionary and after.get("uid") == before.get("uid"):
				var old_level: int = int(before.get("level", 1))
				var new_level: int = int(after.get("level", 1))
				if new_level > old_level or (new_level == old_level and int(after.get("xp", 0)) > int(before.get("xp", 0))):
					return true
				break
	return false
