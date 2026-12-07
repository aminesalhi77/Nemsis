class_name TurnManager
extends Node

signal round_started(round_number: int, turn_order: Array[CharacterStats])
signal turn_ready(active_combatant: CharacterStats, is_player_team: bool)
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
	_start_new_round()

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

	# Strictly turn-by-turn sorted by Speed stat descending!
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

func execute_turn(use_special: bool = false) -> void:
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

	# --- TASK 7: PROCESS START-OF-TURN STATUS EFFECTS (Burn: 5 dmg/turn, Poison: 3 dmg/turn, Freeze: skip turn) ---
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

	if not actor.is_alive():
		combatant_defeated.emit(actor, actor_is_player)
		if _check_combat_end():
			return
		if turn_queue.is_empty():
			_start_new_round()
		else:
			_announce_next_ready_turn()
		return

	if actor.freeze_turns > 0:
		actor.freeze_turns = maxi(0, actor.freeze_turns - 1)
		status_effect_triggered.emit(actor, "Freeze", 0, true)
		status_effects_changed.emit(actor)
		if turn_queue.is_empty():
			_start_new_round()
		else:
			_announce_next_ready_turn()
		return

	var opposing_team: Array[CharacterStats] = enemy_team if actor_is_player else player_team
	var target: CharacterStats = get_first_alive(opposing_team)

	if not target:
		_check_combat_end()
		return

	# Enemy AI automatically fires Special when at 100 Mana; Player chooses via UI (or Auto-Battle)
	var will_special: bool = false
	if actor.can_use_special():
		will_special = use_special or (not actor_is_player)

	perform_attack(actor, target, will_special)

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
	# Strict 7-Element Rock-Paper-Scissors Ring:
	# Pyro(FIRE) -> Terra(EARTH) -> Aqua(WATER) -> Mecha -> Aether -> Umbra -> Prism -> Pyro
	# Strong = 1.5x damage | Weak (reverse direction) = 0.5x damage
	if attacker_element == CharacterStats.Element.NEUTRAL or defender_element == CharacterStats.Element.NEUTRAL:
		return 1.0

	var strong_map: Dictionary = {
		CharacterStats.Element.FIRE: CharacterStats.Element.EARTH,   # Pyro 1.5x vs Sylvan/Terra
		CharacterStats.Element.EARTH: CharacterStats.Element.WATER,  # Terra 1.5x vs Tideborn/Aqua
		CharacterStats.Element.WATER: CharacterStats.Element.MECHA,  # Aqua 1.5x vs Mecha
		CharacterStats.Element.MECHA: CharacterStats.Element.AETHER, # Mecha 1.5x vs Aether
		CharacterStats.Element.AETHER: CharacterStats.Element.UMBRA, # Aether 1.5x vs Umbra
		CharacterStats.Element.UMBRA: CharacterStats.Element.PRISM,  # Umbra 1.5x vs Prism
		CharacterStats.Element.PRISM: CharacterStats.Element.FIRE    # Prism 1.5x vs Pyro
	}

	var weak_map: Dictionary = {
		CharacterStats.Element.FIRE: CharacterStats.Element.WATER,   # Pyro 0.5x vs Tideborn/Aqua
		CharacterStats.Element.EARTH: CharacterStats.Element.FIRE,   # Terra 0.5x vs Pyro
		CharacterStats.Element.WATER: CharacterStats.Element.EARTH,  # Aqua 0.5x vs Terra
		CharacterStats.Element.MECHA: CharacterStats.Element.WATER,  # Mecha 0.5x vs Aqua
		CharacterStats.Element.AETHER: CharacterStats.Element.MECHA, # Aether 0.5x vs Mecha
		CharacterStats.Element.UMBRA: CharacterStats.Element.AETHER, # Umbra 0.5x vs Aether
		CharacterStats.Element.PRISM: CharacterStats.Element.UMBRA   # Prism 0.5x vs Umbra
	}

	if strong_map.get(attacker_element, -1) == defender_element:
		return 1.5
	if weak_map.get(attacker_element, -1) == defender_element:
		return 0.5
	return 1.0
