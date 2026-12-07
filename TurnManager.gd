class_name TurnManager
extends Node

signal turn_started(is_player_turn: bool)
signal attack_performed(attacker: CharacterStats, defender: CharacterStats, damage: int)
signal combat_ended(player_won: bool)

@export var player_stats: CharacterStats
@export var enemy_stats: CharacterStats

var is_player_turn: bool = true
var combat_active: bool = false

func _ready() -> void:
	if not player_stats:
		player_stats = CharacterStats.new("Player", 100, 25, 8, CharacterStats.Element.FIRE)
	if not enemy_stats:
		enemy_stats = CharacterStats.new("Goblin", 80, 18, 4, CharacterStats.Element.EARTH)
	
	start_combat()

func start_combat() -> void:
	combat_active = true
	is_player_turn = true
	print("Combat started between ", player_stats.character_name, " and ", enemy_stats.character_name)
	emit_signal("turn_started", is_player_turn)

func execute_turn(player_action_is_attack: bool = true) -> void:
	if not combat_active:
		return
		
	if is_player_turn:
		if player_action_is_attack:
			perform_attack(player_stats, enemy_stats)
		
		if not enemy_stats.is_alive():
			combat_active = false
			print(enemy_stats.character_name, " was defeated! Player wins!")
			emit_signal("combat_ended", true)
			return
			
		# Switch to enemy turn
		is_player_turn = false
		emit_signal("turn_started", is_player_turn)
		
		# Automatically trigger enemy AI turn
		_process_enemy_turn()

func _process_enemy_turn() -> void:
	if not combat_active:
		return
		
	print(enemy_stats.character_name, "'s turn.")
	perform_attack(enemy_stats, player_stats)
	
	if not player_stats.is_alive():
		combat_active = false
		print(player_stats.character_name, " was defeated! Enemy wins!")
		emit_signal("combat_ended", false)
		return
		
	# Switch back to player turn
	is_player_turn = true
	emit_signal("turn_started", is_player_turn)

func perform_attack(attacker: CharacterStats, defender: CharacterStats) -> void:
	var base_damage = attacker.attack - defender.defense
	var elemental_multiplier = get_elemental_multiplier(attacker.element, defender.element)
	
	var final_damage = int(max(1, base_damage * elemental_multiplier))
	defender.take_damage(final_damage)
	
	print(attacker.character_name, " attacks ", defender.character_name, " for ", final_damage, " damage! (HP left: ", defender.current_health, "/", defender.max_health, ")")
	emit_signal("attack_performed", attacker, defender, final_damage)

func get_elemental_multiplier(attacker_element: CharacterStats.Element, defender_element: CharacterStats.Element) -> float:
	# Simple type effectiveness matrix:
	# Fire beats Earth, Earth beats Water, Water beats Fire
	if attacker_element == CharacterStats.Element.NEUTRAL or defender_element == CharacterStats.Element.NEUTRAL:
		return 1.0
		
	if attacker_element == CharacterStats.Element.FIRE and defender_element == CharacterStats.Element.EARTH:
		return 1.5
	if attacker_element == CharacterStats.Element.EARTH and defender_element == CharacterStats.Element.WATER:
		return 1.5
	if attacker_element == CharacterStats.Element.WATER and defender_element == CharacterStats.Element.FIRE:
		return 1.5
		
	# Disadvantaged matchups
	if attacker_element == CharacterStats.Element.EARTH and defender_element == CharacterStats.Element.FIRE:
		return 0.75
	if attacker_element == CharacterStats.Element.WATER and defender_element == CharacterStats.Element.EARTH:
		return 0.75
	if attacker_element == CharacterStats.Element.FIRE and defender_element == CharacterStats.Element.WATER:
		return 0.75
		
	return 1.0
