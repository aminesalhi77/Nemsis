extends SceneTree
## Synthetic records only; no saves read or written.
const Review = preload("res://Scripts/World/IslandFineGridReview.gd")
const Layout = preload("res://Scripts/World/FloatingIslandLayout.gd")
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func _initialize() -> void:
	var islands: Array = Layout.grids()
	var original: Array = [{"scene_path": "res://Scenes/Buildings/TownHall.tscn", "building_name": "TownHall", "grid_x": 1, "grid_y": 1, "size_x": 2, "size_y": 2, "current_level": 1, "stored_gold": 7, "upgrade_time_remaining": 10.5}]
	var unchanged: Array = original.duplicate(true)
	var review: Dictionary = Review.create(original, islands)
	check(review.get("ok", false), "valid v1 base creates a review")
	if not review.get("ok", false):
		quit(1)
		return
	check(not Review.confirm_copy(review, original, islands, false)["ok"], "approval required")
	var updated: Array = original.duplicate(true)
	updated[0]["stored_gold"] = 20
	updated[0]["upgrade_time_remaining"] = 7.5
	var prepared: Dictionary = Review.confirm_copy(review, updated, islands, true)
	check(prepared.get("ok", false) and prepared["records"][0]["stored_gold"] == 20, "only volatile data can refresh")
	check(original == unchanged, "input unchanged")
	var moved: Array = original.duplicate(true)
	moved[0]["grid_x"] = 2
	check(Review.confirm_copy(review, moved, islands, true)["reason"] == "stale_review", "move invalidates approval")
	var altered: Dictionary = review.duplicate(true)
	altered["converted"][0]["grid_x"] = 100
	check(Review.confirm_copy(altered, original, islands, true)["reason"] == "modified_review", "modified preview rejected")
	var bad: Array = original.duplicate(true)
	bad[0]["scene_path"] = "res://does-not-exist.tscn"
	bad[0]["building_name"] = "MissingBuilding"
	check(not Review.create(bad, islands).get("ok", false), "missing scene rejected")
	quit(1 if failures else 0)
