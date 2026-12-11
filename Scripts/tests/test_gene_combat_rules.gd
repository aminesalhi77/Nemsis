extends SceneTree
## Runtime coverage for later PC testing; do not launch Godot in this workspace.
var failures := 0
func check(condition: bool, what: String) -> void:
	if not condition:
		failures += 1
		push_error(what)

func _initialize() -> void:
	var manager := TurnManager.new()
	var attacker := CharacterStats.new("Ember Serpent", 500, 100, 0, 50, CharacterStats.Element.FIRE, "mutant_112")
	var defender := CharacterStats.new("Target", 500, 10, 999, 10)
	defender.genes = ["Aqua", "Terra"]
	manager.selected_attack_id = "ember_serpent_breath"
	manager.defer_damage_until_impact = true
	manager.perform_attack(attacker, defender)
	check(defender.current_health == 500, "No HP change before impact")
	manager.commit_attack_impact()
	check(defender.current_health == 375, "Attack gene versus first gene gives +25%; defense ignored")
	manager.commit_attack_impact()
	check(defender.current_health == 375, "Impact cannot apply damage twice")
	check(attacker.current_mana == 0, "No mana generated or spent")
	var moves := MutantMoves.for_fighter(attacker)
	check(moves.size() == 4, "Legendary authored mutant exposes four attacks")
	check(MutantMoves.first_gene(defender) == "Aqua", "First gene, not later gene")
	manager.free()
	quit(1 if failures else 0)
