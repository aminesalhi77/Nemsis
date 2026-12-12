extends SceneTree
## Manual visual-spec test; the sampled Building nodes never enter the tree.
const Art = preload("res://Scripts/World/IslandBuildingArtPreview.gd")
var failures: int = 0
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)
func _run() -> void:
	var scenes: Array[String] = ["Aviary", "Blacksmith", "BuilderHut", "CoralReefTemple", "CrystalFont", "DNASplicer", "DefenseTower", "GoldMine", "GoldVault", "ImperialStatue", "LavaDragonLair", "LushForest", "ManaWell", "Marketplace", "MilitaryBarracks", "TownHall"]
	for name: String in scenes:
		var path: String = "res://Scenes/Buildings/%s.tscn" % name
		var level_one: Dictionary = Art.describe(path, 1)
		check(not level_one.is_empty() and level_one["texture"] != null, name + " supplies level-one art")
		if not level_one.is_empty():
			var visual: Node2D = Art.make_visual(level_one, Vector2(36, 18))
			check(visual != null and visual.get_node_or_null("PreviewGroundShadow") != null, name + " has preview shadow")
			if visual:
				visual.free()
	for name: String in ["TownHall", "GoldMine"]:
		var path: String = "res://Scenes/Buildings/%s.tscn" % name
		check(Art.describe(path, 3)["footprint"] == Vector2i(2, 2), name + " level 3 footprint")
		check(Art.describe(path, 4)["footprint"] == Vector2i(3, 3), name + " level 4 footprint")
		check(Art.describe(path, 8)["footprint"] == Vector2i(4, 4), name + " level 8 footprint")
	quit(1 if failures else 0)
