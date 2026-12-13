extends SceneTree
## Isolated data validation fixture; not executed here without Godot.
const Reveal = preload("res://Scripts/UI/BreederReveal.gd")
func _initialize() -> void:
	var reveal := Reveal.new()
	var first := {"genes": ["Pyro", "Terra"]}
	var second := {"genes": ["Aqua"]}
	var child := {"id": "mutant_109", "name": "Abyssal Diver", "genes": ["Aqua", "Mecha", "Umbra"]}
	assert(reveal.configure(first, second, child))
	assert(reveal._parent_pool == ["Pyro", "Terra", "Aqua"])
	assert(reveal._result_genes == ["Aqua", "Mecha", "Umbra"])
	child.genes[0] = "Prism"
	assert(reveal._result_genes[0] == "Aqua")
	assert(not reveal.configure({"genes": []}, second, child))
	assert(not reveal.configure(first, second, {"id": "x", "genes": ["NotAGene"]}))
	reveal.free()
	print("Breeder reveal validation fixture passed")
	quit()
