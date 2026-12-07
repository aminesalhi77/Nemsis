extends Node

var turn_manager: TurnManager
var log_label: Label

func _ready():
	log_label = Label.new()
	log_label.position = Vector2(50, 800) 
	add_child(log_label)
	log_label.text = "--- BATTLE START ---\n"
	
	turn_manager = TurnManager.new()
	# We will update these stats later to use your JSON data
	turn_manager.player_stats = CharacterStats.new("Hero", 100, 25, 8, CharacterStats.Element.FIRE)
	turn_manager.enemy_stats = CharacterStats.new("Goblin", 80, 18, 4, CharacterStats.Element.EARTH)
	add_child(turn_manager)
	
	turn_manager.attack_performed.connect(_on_attack_performed)
	
	# Listen for the combat ending!
	turn_manager.combat_ended.connect(_on_combat_ended)
	
	await get_tree().create_timer(0.5).timeout
	_run_test_battle()

func _run_test_battle():
	for i in range(1, 5):
		if turn_manager.combat_active:
			turn_manager.execute_turn(true)
			await get_tree().create_timer(1.5).timeout

func _on_attack_performed(attacker: CharacterStats, defender: CharacterStats, damage: int):
	log_label.text += attacker.character_name + " hits " + defender.character_name + " for " + str(damage) + " damage!\n"
	log_label.text += defender.character_name + " HP: " + str(defender.current_health) + "\n\n"

# --- NEW FUNCTION: Handle victory/defeat ---
func _on_combat_ended(player_won: bool):
	if player_won:
		log_label.text += "\nVICTORY! Gained 500 Gold!"
		# Add gold to our GameManager Autoload
		GameManager.add_gold(500) 
	else:
		log_label.text += "\nDEFEAT... Return to base."
		
	# Wait 3 seconds so the player can read the result, then go back to base
	await get_tree().create_timer(3.0).timeout
	get_node("/root/Main").go_to_base()
