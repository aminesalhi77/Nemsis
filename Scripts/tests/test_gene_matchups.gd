extends SceneTree
## Run in Godot when runtime testing is allowed; no scene or saves are touched.
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var names: Array = GeneMatchups.CHART.data["genes"]
	check(names.size() == 7, "Seven distinct genes")
	for a in names:
		var values: Array[float] = []
		for b in names:
			var m := GeneMatchups.multiplier(a, b)
			values.append(m)
			var reverse := GeneMatchups.multiplier(b, a)
			check(is_equal_approx(m + reverse, 2.0), "%s / %s reverse symmetry" % [a, b])
		check(values.count(1.5) == 1 and values.count(1.25) == 1, "Two strong targets")
		check(values.count(0.5) == 1 and values.count(0.75) == 1, "Two weak targets")
		check(values.count(1.0) == 3, "Same gene and two neutral targets")
	check(GeneMatchups.versus_first_gene("Pyro", ["Terra", "Prism"]) == 1.5, "First gene is authoritative")
	check(GeneMatchups.versus_first_gene("Pyro", ["Prism", "Terra"]) == 0.5, "Order matters")
	check(GeneMatchups.versus_first_gene("Pyro", ["unknown", "Terra"]) == 1.0, "Never skip first gene")
	check(GeneMatchups.damage(100, "Pyro", ["Aqua"]) == 125, "Damage example")
	check(GeneMatchups.multiplier("fire", "earth") == 1.5, "Legacy aliases")
	check(GeneMatchups.multiplier("unknown", "Pyro") == 1.0, "Unknown is neutral")
	quit(1 if failures else 0)
