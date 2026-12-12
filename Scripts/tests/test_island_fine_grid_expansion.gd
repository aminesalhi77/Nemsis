extends SceneTree
## Synthetic grid checks only; never reads or writes player saves.
const Fine = preload("res://Scripts/World/IslandFineGridDraft.gd")
const Expand = preload("res://Scripts/World/IslandFineGridExpansion.gd")
const Layout = preload("res://Scripts/World/FloatingIslandLayout.gd")
const Adapter = preload("res://Scripts/World/IslandWorldAdapter.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var fine: Array = Fine.refine_layout(Layout.grids())
	var original: Array = fine.duplicate(true)
	var extended: Array = Expand.extend(fine)
	check(extended.size() == 3 and fine == original, "expansion does not mutate its input")
	if extended.size() != 3:
		quit(1)
		return
	var old_adapter = Adapter.new()
	var new_adapter = Adapter.new()
	check(old_adapter.configure(fine) and new_adapter.configure(extended), "namespaces remain valid")
	for old: Dictionary in fine:
		var base: Vector2i = old["global_origin"]
		var size: Vector2i = old["size"]
		for x in range(size.x):
			for y in range(size.y):
				var cell := base + Vector2i(x, y)
				check(new_adapter.global_to_local(cell) == old_adapter.global_to_local(cell), "old cell remains valid and unchanged")
	check(new_adapter.footprint_fits(Vector2i(15, 9), Vector2i(2, 2)), "adjacent extra strip can fit a 2x2 footprint")
	check(not new_adapter.footprint_fits(Vector2i(16, 2), Vector2i.ONE), "unapproved extra cell remains blocked")
	var invalid: Array = fine.duplicate(true)
	invalid[0]["size"] = Vector2i(17, 16)
	check(Expand.extend(invalid).is_empty(), "unexpected base fails closed")
	quit(1 if failures else 0)
