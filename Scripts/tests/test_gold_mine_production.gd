extends SceneTree
## Manual Godot test for a disposable development environment. Not run by the
## offline verifier: instantiate scenes without adding them to the tree.
const MineScene = preload("res://Scenes/Buildings/GoldMine.tscn")
const EXPECTED: Array[int] = [25, 40, 60, 85, 115, 150, 190, 235, 285, 340]
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _run() -> void:
	var mine: Building = MineScene.instantiate() as Building
	for i in range(EXPECTED.size()):
		mine.current_level = i + 1
		check(mine.get_income_per_tick() == EXPECTED[i], "base income for level %d" % (i + 1))
	mine.apply_saved_state({"current_level": 10, "income": 12800, "stored_gold": 50, "max_storage": 1000})
	check(mine.get_income_per_tick() == 340, "old saved income uses level 10 curve")
	check(mine.stored_gold == 50 and mine.max_storage == 1000, "restore retains gold and storage")
	mine.accumulate_tick_income(1.5)
	check(mine.stored_gold == 560, "multiplier applies once to the new rate")
	mine.stored_gold = 900
	mine.accumulate_tick_income(1.0)
	check(mine.stored_gold == 1000, "production respects mine storage")
	var saved: Dictionary = mine.serialize_building()
	check(int(saved.get("income", -1)) == 340, "new saves serialize effective base rate")
	mine.free()
	quit(1 if failures else 0)
