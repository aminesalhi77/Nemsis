class_name TurnManager
extends Node

signal round_started(round_number: int, turn_order: Array[CharacterStats])
signal turn_ready(active_combatant: CharacterStats, is_player_team: bool)
signal attack_performed(attacker: CharacterStats, defender: CharacterStats, damage: int)
signal combatant_defeated(combatant: CharacterStats, was_player_team: bool)
signal combat_ended(player_won: bool)

@export var player_team: Array[CharacterStats] = []
@export var enemy_team: Array[CharacterStats] = []

var turn_queue: Array[CharacterStats] = []
var current_round: int = 0
var combat_active: bool = false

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

	_assign_formations_and_apply_traits(player_team)
	_assign_formations_and_apply_traits(enemy_team)

	combat_active = true
	current_round = 0
	turn_queue.clear()
	_start_new_round()

func _assign_formations_and_apply_traits(team: Array[CharacterStats]) -> void:
	for idx in range(team.size()):
		var fighter: CharacterStats = team[idx]
		if not fighter:
			continue

		# Assign formation slot by index: 0 = Vanguard (front), 1 = Center, 2+ = Flank (back)
		if idx == 0:
			fighter.formation_slot = CharacterStats.FormationSlot.VANGUARD
		elif idx == 1:
			fighter.formation_slot = CharacterStats.FormationSlot.CENTER
		else:
			fighter.formation_slot = CharacterStats.FormationSlot.FLANK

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

func _start_new_round() -> void:
	if not combat_active:
		return

	if _check_combat_end():
		return

	current_round += 1
	turn_queue.clear()

	for fighter in player_team:
		if fighter and fighter.is_alive():
			turn_queue.append(fighter)

	for fighter in enemy_team:
		if fighter and fighter.is_alive():
			turn_queue.append(fighter)

	turn_queue.sort_custom(func(a: CharacterStats, b: CharacterStats) -> bool:
		if a.speed == b.speed:
			return is_player_combatant(a) and not is_player_combatant(b)
		return a.speed > b.speed
	)

	round_started.emit(current_round, turn_queue.duplicate())
	_announce_next_ready_turn()

func _announce_next_ready_turn() -> void:
	_prune_dead_from_queue()
	if _check_combat_end():
		return

	if turn_queue.is_empty():
		_start_new_round()
		return

	var next_actor: CharacterStats = turn_queue[0]
	turn_ready.emit(next_actor, is_player_combatant(next_actor))

func execute_turn() -> void:
	if not combat_active:
		return

	_prune_dead_from_queue()
	if _check_combat_end():
		return

	if turn_queue.is_empty():
		_start_new_round()
		if not combat_active or turn_queue.is_empty():
			return

	var actor: CharacterStats = turn_queue.pop_front()
	if not actor or not actor.is_alive():
		_announce_next_ready_turn()
		return

	var actor_is_player: bool = is_player_combatant(actor)
	var opposing_team: Array[CharacterStats] = enemy_team if actor_is_player else player_team
	var target: CharacterStats = get_first_alive(opposing_team)

	if not target:
		_check_combat_end()
		return

	perform_attack(actor, target)

	if not target.is_alive():
		turn_queue.erase(target)
		combatant_defeated.emit(target, not actor_is_player)

	if _check_combat_end():
		return

	if turn_queue.is_empty():
		_start_new_round()
	else:
		_announce_next_ready_turn()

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

func perform_attack(attacker: CharacterStats, defender: CharacterStats) -> void:
	var raw_damage: float = float(attacker.attack) - float(defender.defense) * 0.55
	var elemental_multiplier: float = get_elemental_multiplier(attacker.element, defender.element)

	# Formation Modifiers:
	# Flank (back) deals +10% damage; Vanguard (front) takes -10% damage
	var attacker_formation_mult: float = 1.10 if attacker.formation_slot == CharacterStats.FormationSlot.FLANK else 1.0
	var defender_formation_mult: float = 0.90 if defender.formation_slot == CharacterStats.FormationSlot.VANGUARD else 1.0

	var combined_mult: float = elemental_multiplier * attacker_formation_mult * defender_formation_mult
	var final_damage: int = maxi(4, int(round(maxf(4.0, raw_damage) * combined_mult)))

	defender.take_damage(final_damage)
	attack_performed.emit(attacker, defender, final_damage)

func get_elemental_multiplier(attacker_element: CharacterStats.Element, defender_element: CharacterStats.Element) -> float:
	if attacker_element == CharacterStats.Element.NEUTRAL or defender_element == CharacterStats.Element.NEUTRAL:
		return 1.0

	if attacker_element == CharacterStats.Element.FIRE and defender_element == CharacterStats.Element.EARTH:
		return 1.5
	if attacker_element == CharacterStats.Element.EARTH and defender_element == CharacterStats.Element.WATER:
		return 1.5
	if attacker_element == CharacterStats.Element.WATER and defender_element == CharacterStats.Element.FIRE:
		return 1.5

	if attacker_element == CharacterStats.Element.EARTH and defender_element == CharacterStats.Element.FIRE:
		return 0.75
	if attacker_element == CharacterStats.Element.WATER and defender_element == CharacterStats.Element.EARTH:
		return 0.75
	if attacker_element == CharacterStats.Element.FIRE and defender_element == CharacterStats.Element.WATER:
		return 0.75

	if attacker_element == CharacterStats.Element.AETHER and defender_element == CharacterStats.Element.UMBRA:
		return 1.35
	if attacker_element == CharacterStats.Element.UMBRA and defender_element == CharacterStats.Element.PRISM:
		return 1.35
	if attacker_element == CharacterStats.Element.PRISM and defender_element == CharacterStats.Element.MECHA:
		return 1.35
	if attacker_element == CharacterStats.Element.MECHA and defender_element == CharacterStats.Element.AETHER:
		return 1.35

	return 1.0
