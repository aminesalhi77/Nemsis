class_name TurnManager
extends Node

signal round_started(round_number: int, turn_order: Array[CharacterStats])
signal turn_ready(active_combatant: CharacterStats, is_player_team: bool)
signal turn_ended_without_attack(actor: CharacterStats, reason: String)
signal attack_performed(attacker: CharacterStats, defender: CharacterStats, damage: int, elemental_mult: float, was_special: bool)
signal mana_changed(combatant: CharacterStats, new_mana: int)
signal attack_impact_committed()
signal status_effects_changed(combatant: CharacterStats)
signal status_effect_triggered(combatant: CharacterStats, status_name: String, damage: int, skipped_turn: bool)
signal combatant_defeated(combatant: CharacterStats, was_player_team: bool)
signal combat_ended(player_won: bool)
signal campaign_boss_ability_triggered(combatant: CharacterStats, ability: Dictionary)
signal combat_rule_event(combatant: CharacterStats, event: String)

const CampaignBossRules = preload("res://Scripts/Campaign/ArenaIBossRules.gd")
const CombatMitigation = preload("res://Scripts/Campaign/CombatMitigation.gd")

@export var player_team: Array[CharacterStats] = []
@export var enemy_team: Array[CharacterStats] = []

var turn_queue: Array[CharacterStats] = []
var current_round: int = 0
var combat_active: bool = false
var selected_attack_id: String = ""
var defer_damage_until_impact: bool = false
var _pending_impact: Dictionary = {}

const MAX_QUEUE_ADVANCE_ITERS: int = 16

const TRAIT_MODIFIERS: Dictionary = {
	"Stoic": {"def": 5},
	"Frenzied": {"atk": 5, "spd": -2},
	"Swift": {"spd": 10},
	"Juggernaut": {"hp": 45, "spd": -3},
	"Ruthless": {"atk": 7, "def": -2},
	"Vigilant": {"def": 3, "spd": 5}
}

func _ready() -> void:
	if not player_team.is_empty() and not enemy_team.is_empty():
		start_combat()

func start_combat() -> void:
	if player_team.is_empty() or enemy_team.is_empty():
		return

	_assign_formations_and_apply_modifiers(player_team)
	_assign_formations_and_apply_modifiers(enemy_team)

	combat_active = true
	current_round = 0
	turn_queue.clear()
	_advance_to_next_living_turn()

func _assign_formations_and_apply_modifiers(team: Array[CharacterStats]) -> void:
	for idx in range(team.size()):
		var fighter: CharacterStats = team[idx]
		if not fighter:
			continue

		if idx == 0:
			fighter.formation_slot = CharacterStats.FormationSlot.VANGUARD
		elif idx == 1:
			fighter.formation_slot = CharacterStats.FormationSlot.CENTER
		else:
			fighter.formation_slot = CharacterStats.FormationSlot.FLANK

		fighter.apply_rarity_scaling_once()
		_apply_trait_modifier(fighter)

func _apply_trait_modifier(fighter: CharacterStats) -> void:
	if not fighter or fighter.trait_applied:
		return

	var mods: Dictionary = TRAIT_MODIFIERS.get(fighter.character_trait, {})
	if mods.has("hp"):
		var hp_delta: int = int(mods["hp"])
		fighter.max_health = maxi(10, fighter.max_health + hp_delta)
		fighter.current_health = maxi(1, fighter.current_health + hp_delta)
	if mods.has("atk"):
		fighter.attack = maxi(1, fighter.attack + int(mods["atk"]))
	if mods.has("def"):
		fighter.defense = maxi(0, fighter.defense + int(mods["def"]))
	if mods.has("spd"):
		fighter.speed = maxi(1, fighter.speed + int(mods["spd"]))

	fighter.trait_applied = true

func _populate_new_round_queue() -> void:
	current_round += 1
	turn_queue.clear()

	for fighter in player_team:
		if fighter and fighter.is_alive():
			turn_queue.append(fighter)

	for fighter in enemy_team:
		if fighter and fighter.is_alive():
			turn_queue.append(fighter)

	# Strictly turn-by-turn sorted by Speed stat descending!
	turn_queue.sort_custom(func(a: CharacterStats, b: CharacterStats) -> bool:
		if a.speed == b.speed:
			return is_player_combatant(a) and not is_player_combatant(b)
		return a.speed > b.speed
	)

	round_started.emit(current_round, turn_queue.duplicate())

# Bounded non-recursive queue guard (max 16 iterations) so combat can never stall on dead units or empty rounds
func _advance_to_next_living_turn() -> void:
	var guard: int = 0
	while guard < MAX_QUEUE_ADVANCE_ITERS:
		guard += 1
		if not combat_active:
			return

		_prune_dead_from_queue()
		if _check_combat_end():
			return

		if turn_queue.is_empty():
			_populate_new_round_queue()
			_prune_dead_from_queue()
			if _check_combat_end():
				return
			if turn_queue.is_empty():
				combat_active = false
				return

		var next_actor: CharacterStats = turn_queue[0]
		if next_actor and next_actor.is_alive():
			turn_ready.emit(next_actor, is_player_combatant(next_actor))
			return

		# Safety: drop invalid front entry and continue loop
		turn_queue.pop_front()

func execute_turn(_use_special: bool = false, preferred_target: CharacterStats = null) -> void:
	if not combat_active:
		turn_ended_without_attack.emit(null, "combat_inactive")
		return

	_prune_dead_from_queue()
	if _check_combat_end():
		turn_ended_without_attack.emit(null, "combat_ended")
		return

	if turn_queue.is_empty():
		_populate_new_round_queue()
		_prune_dead_from_queue()
		if _check_combat_end() or turn_queue.is_empty():
			turn_ended_without_attack.emit(null, "empty_queue")
			return

	var actor: CharacterStats = null
	var pop_guard: int = 0
	while not turn_queue.is_empty() and pop_guard < MAX_QUEUE_ADVANCE_ITERS:
		pop_guard += 1
		var candidate: CharacterStats = turn_queue.pop_front()
		if candidate and candidate.is_alive():
			actor = candidate
			break

	if not actor or not actor.is_alive():
		_advance_to_next_living_turn()
		turn_ended_without_attack.emit(actor, "dead_actor_skipped")
		return

	var actor_is_player: bool = is_player_combatant(actor)

	# --- PROCESS START-OF-TURN STATUS EFFECTS (Burn: 5 dmg/turn, Poison: 3 dmg/turn, Freeze: skip turn) ---
	if actor.burn_turns > 0 and actor.is_alive():
		actor.burn_turns = maxi(0, actor.burn_turns - 1)
		actor.take_damage(5)
		status_effect_triggered.emit(actor, "Burn", 5, false)
		status_effects_changed.emit(actor)

	if actor.poison_turns > 0 and actor.is_alive():
		actor.poison_turns = maxi(0, actor.poison_turns - 1)
		actor.take_damage(3)
		status_effect_triggered.emit(actor, "Poison", 3, false)
		status_effects_changed.emit(actor)

	# Guard 1: Actor died from Burn/Poison DoT before attacking!
	if not actor.is_alive():
		actor.clear_status_effects()
		status_effects_changed.emit(actor)
		_prune_dead_from_queue()
		combatant_defeated.emit(actor, actor_is_player)
		if not _check_combat_end():
			_advance_to_next_living_turn()
		turn_ended_without_attack.emit(actor, "dot_death")
		return

	# Freeze and stun are distinct. A stun consumes one actor turn, even if
	# the actor is also frozen; freeze itself remains for its own later turn.
	if actor.stun_turns > 0:
		actor.stun_turns = maxi(0, actor.stun_turns - 1)
		status_effect_triggered.emit(actor, "Stun", 0, true)
		status_effects_changed.emit(actor)
		_prune_dead_from_queue()
		if not _check_combat_end():
			_advance_to_next_living_turn()
		turn_ended_without_attack.emit(actor, "stunned_skip")
		return

	# Guard 2: Actor is Frozen and skips their turn!
	if actor.freeze_turns > 0:
		actor.freeze_turns = maxi(0, actor.freeze_turns - 1)
		status_effect_triggered.emit(actor, "Freeze", 0, true)
		status_effects_changed.emit(actor)
		_prune_dead_from_queue()
		if not _check_combat_end():
			_advance_to_next_living_turn()
		turn_ended_without_attack.emit(actor, "frozen_skip")
		return

	# Only campaign-drafted bosses have a passive; ordinary arena combat is unchanged.
	if not actor_is_player and not actor.campaign_boss_passive.is_empty():
		var ability := CampaignBossRules.on_turn(actor)
		if not ability.is_empty():
			campaign_boss_ability_triggered.emit(actor, ability)

	# Target Resolution: Player hits manual preferred_target if alive in enemy_team; fallback to first alive
	var opposing_team: Array[CharacterStats] = enemy_team if actor_is_player else player_team
	var target: CharacterStats = null
	if actor_is_player and preferred_target and preferred_target.is_alive() and enemy_team.has(preferred_target):
		target = preferred_target
	else:
		target = get_first_alive(opposing_team)

	if not target:
		_check_combat_end()
		turn_ended_without_attack.emit(actor, "no_valid_target")
		return

	perform_attack(actor, target, false)
	selected_attack_id = ""
	if not _pending_impact.is_empty():
		await attack_impact_committed

	_prune_dead_from_queue()
	if not target.is_alive():
		combatant_defeated.emit(target, not actor_is_player)

	if _check_combat_end():
		return

	_advance_to_next_living_turn()

func is_player_combatant(combatant: CharacterStats) -> bool:
	return player_team.has(combatant)

func get_current_actor() -> CharacterStats:
	_prune_dead_from_queue()
	if turn_queue.is_empty():
		return null
	return turn_queue[0]

func get_first_alive(team: Array[CharacterStats]) -> CharacterStats:
	for member in team:
		if member and member.is_alive():
			return member
	return null

func is_team_alive(team: Array[CharacterStats]) -> bool:
	return get_first_alive(team) != null

func _prune_dead_from_queue() -> void:
	var alive_only: Array[CharacterStats] = []
	for fighter in turn_queue:
		if fighter and fighter.is_alive():
			alive_only.append(fighter)
	turn_queue = alive_only

func _check_combat_end() -> bool:
	if not combat_active:
		return true

	var players_alive: bool = is_team_alive(player_team)
	var enemies_alive: bool = is_team_alive(enemy_team)

	if not enemies_alive:
		combat_active = false
		turn_queue.clear()
		combat_ended.emit(true)
		return true

	if not players_alive:
		combat_active = false
		turn_queue.clear()
		combat_ended.emit(false)
		return true

	return false

func perform_attack(attacker: CharacterStats, defender: CharacterStats, _is_special: bool = false) -> void:
	var move: Dictionary = MutantMoves.find(attacker, selected_attack_id)
	var attack_gene: String = str(move.get("gene", ""))
	var defender_gene: String = MutantMoves.first_gene(defender)
	var elemental_multiplier: float = GeneMatchups.multiplier(attack_gene, defender_gene)
	var base_damage: int = maxi(0, int(move.get("damage", attacker.attack)))
	var raw_damage: int = maxi(0, int(round(float(base_damage) * elemental_multiplier)))
	var projected: Dictionary = CombatMitigation.resolve(raw_damage, defender.defense_buff_active, defender.shield_points)
	var final_damage: int = int(projected.damage)
	var stuns: bool = attacker.is_boss and attacker.campaign_boss_passive == "concussion" and attacker.campaign_boss_turns > 0 and attacker.campaign_boss_turns % 3 == 0
	_pending_impact = {"defender": defender, "raw_damage": raw_damage, "stuns": stuns}
	if not defer_damage_until_impact:
		commit_attack_impact()
	if AudioManager:
		AudioManager.play_combat_attack(false)
	attack_performed.emit(attacker, defender, final_damage, elemental_multiplier, false)

func commit_attack_impact() -> void:
	if _pending_impact.is_empty():
		return
	var defender: CharacterStats = _pending_impact.get("defender") as CharacterStats
	var raw_damage: int = int(_pending_impact.get("raw_damage", 0))
	var stuns: bool = bool(_pending_impact.get("stuns", false))
	_pending_impact.clear()
	if defender and defender.is_alive():
		var impact: Dictionary = CombatMitigation.resolve(raw_damage, defender.defense_buff_active, defender.shield_points)
		defender.shield_points = int(impact.shield)
		if int(impact.absorbed) > 0:
			combat_rule_event.emit(defender, "armor_deflected")
		if impact.shield_broken:
			combat_rule_event.emit(defender, "shield_broken")
		defender.take_damage(int(impact.damage))
		if int(impact.absorbed) > 0:
			status_effects_changed.emit(defender)
		if stuns and defender.is_alive() and int(impact.damage) > 0:
			defender.stun_turns = maxi(defender.stun_turns, 1)
			status_effects_changed.emit(defender)
		if not defender.is_alive():
			defender.clear_status_effects()
			status_effects_changed.emit(defender)
	attack_impact_committed.emit()

# Compatibility helper for older callers. New combat uses the selected move gene.
func get_elemental_multiplier(attacker_element: CharacterStats.Element, defender_element: CharacterStats.Element) -> float:
	return GeneMatchups.multiplier(MutantMoves._element_gene(attacker_element), MutantMoves._element_gene(defender_element))
