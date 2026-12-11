extends SceneTree
## Runtime tests for later PC review; not run during this task.
var failures: int = 0
func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)

func _initialize() -> void:
	check(GeneCombatRoster.readiness("mutant_011").get("actual") == 2, "Cheester has two attacks")
	check(GeneCombatRoster.readiness("mutant_112").get("actual") == 4, "Ember Serpent has four attacks")
	check(GeneCombatRoster.readiness("mutant_113").get("actual") == 3, "Crow Reactor has three attacks")
	check(not GeneCombatRoster.readiness("missing").get("ready"), "Unknown mutant is not falsely ready")
	check(GeneCombatRoster.primary_gene("mutant_112", "") == "Pyro", "First catalog gene")
	var preview := GeneCombatRoster.preview_damage("mutant_112", "ember_serpent_breath", 100, ["Aqua", "Terra"])
	check(preview.get("valid") and preview.get("damage") == 125, "Chosen gene against first target gene")
	check(not GeneCombatRoster.preview_damage("mutant_112", "missing", 100, ["Aqua"]).get("valid"), "Unknown attack rejected")
	quit(1 if failures else 0)
