class_name TurnManager
extends Node

signal round_started(round_number: int, turn_order: Array[CharacterStats])
signal turn_ready(active_combatant: CharacterStats, is_player_team: bool)
signal turn_ended_without_attack(actor: CharacterStats, reason: String)
signal attack_performed(attacker: CharacterStats, defender: CharacterStats, damage: int, elemental_mult: float, was_special: bool)
signal mana_changed(combatant: CharacterStats, new_mana: int)
signal status_effects_changed(combatant: CharacterStats)
signal status_effect_triggered(combatant: CharacterStats, status_name: String, damage: int, skipped_turn: bool)
signal combatant_defeated(combatant: CharacterStats, was_player_team: bool)
signal combat_ended(player_won: bool)

@export var player_team: Array[CharacterStats] = []
@export var enemy_team: Array[CharacterStats] = []

var turn_queue: Array[CharacterStats] = []
var current_round: int = 0
var combat_active: bool = false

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

func execute_turn(use_special: bool = false, preferred_target: CharacterStats = null) -> void:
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

	var will_special: bool = false
	if actor.can_use_special():
		will_special = use_special or (not actor_is_player)

	perform_attack(actor, target, will_special)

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

func perform_attack(attacker: CharacterStats, defender: CharacterStats, is_special: bool = false) -> void:
	var raw_damage: float = float(attacker.attack) - float(defender.defense) * 0.55
	var elemental_multiplier: float = get_elemental_multiplier(attacker.element, defender.element)
	var special_mult: float = 2.5 if is_special else 1.0

	var attacker_formation_mult: float = 1.10 if attacker.formation_slot == CharacterStats.FormationSlot.FLANK else 1.0
	var defender_formation_mult: float = 0.90 if defender.formation_slot == CharacterStats.FormationSlot.VANGUARD else 1.0

	var combined_mult: float = elemental_multiplier * attacker_formation_mult * defender_formation_mult * special_mult
	var final_damage: int = maxi(4, int(round(maxf(4.0, raw_damage) * combined_mult)))

	if is_special:
		attacker.consume_all_mana()
	else:
		attacker.gain_mana(CharacterStats.MANA_PER_BASIC_ATTACK)
	mana_changed.emit(attacker, attacker.current_mana)

	defender.take_damage(final_damage)
	if defender.is_alive():
		_try_inflict_status_effect(attacker, defender, is_special)
	else:
		defender.clear_status_effects()
		status_effects_changed.emit(defender)
	if AudioManager:
		AudioManager.play_combat_attack(is_special)
	attack_performed.emit(attacker, defender, final_damage, elemental_multiplier, is_special)

func _try_inflict_status_effect(attacker: CharacterStats, defender: CharacterStats, is_special: bool) -> void:
	var proc_chance: float = 0.65 if is_special else 0.30
	if randf() > proc_chance:
		return

	match attacker.element:
		CharacterStats.Element.FIRE, CharacterStats.Element.PRISM:
			defender.burn_turns = maxi(defender.burn_turns, 3 if is_special else 2)
			status_effects_changed.emit(defender)
		CharacterStats.Element.WATER, CharacterStats.Element.AETHER:
			defender.freeze_turns = maxi(defender.freeze_turns, 1)
			status_effects_changed.emit(defender)
		CharacterStats.Element.EARTH, CharacterStats.Element.UMBRA, CharacterStats.Element.MECHA:
			defender.poison_turns = maxi(defender.poison_turns, 3 if is_special else 2)
			status_effects_changed.emit(defender)

func get_elemental_multiplier(attacker_element: CharacterStats.Element, defender_element: CharacterStats.Element) -> float:
	if attacker_element == CharacterStats.Element.NEUTRAL or defender_element == CharacterStats.Element.NEUTRAL:
		return 1.0

	var strong_map: Dictionary = {
		CharacterStats.Element.FIRE: CharacterStats.Element.EARTH,
		CharacterStats.Element.EARTH: CharacterStats.Element.WATER,
		CharacterStats.Element.WATER: CharacterStats.Element.MECHA,
		CharacterStats.Element.MECHA: CharacterStats.Element.AETHER,
		CharacterStats.Element.AETHER: CharacterStats.Element.UMBRA,
		CharacterStats.Element.UMBRA: CharacterStats.Element.PRISM,
		CharacterStats.Element.PRISM: CharacterStats.Element.FIRE
	}

	var weak_map: Dictionary = {
		CharacterStats.Element.FIRE: CharacterStats.Element.WATER,
		CharacterStats.Element.EARTH: CharacterStats.Element.FIRE,
		CharacterStats.Element.WATER: CharacterStats.Element.EARTH,
		CharacterStats.Element.MECHA: CharacterStats.Element.WATER,
		CharacterStats.Element.AETHER: CharacterStats.Element.MECHA,
		CharacterStats.Element.UMBRA: CharacterStats.Element.AETHER,
		CharacterStats.Element.PRISM: CharacterStats.Element.UMBRA
	}

	if strong_map.get(attacker_element, -1) == defender_element:
		return 1.5
	if weak_map.get(attacker_element, -1) == defender_element:
		return 0.5
	return 1.0
