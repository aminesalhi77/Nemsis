extends SceneTree
## Manual test with synthetic dictionaries, never real saves.
const Draft = preload("res://Scripts/World/IslandMigrationDraft.gd")
var failures: int = 0
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)
func _run() -> void:
	var islands: Array = [{"id":"one", "origin":Vector2.ZERO, "axis_x":Vector2(32,16), "axis_y":Vector2(-32,16), "size":Vector2i(4,4)}]
	var records: Array = [{"building_name":"Hall", "grid_x":5, "grid_y":-4, "size_x":2, "size_y":2, "current_level":7, "extra":{"gold":25}}]
	var original: Array = records.duplicate(true)
	var draft: Dictionary = Draft.create(records, islands)
	check(not Draft.prepare_copy(records, islands, draft, false)["ok"], "no draft without explicit approval")
	var prepared: Dictionary = Draft.prepare_copy(records, islands, draft, true)
	check(prepared["ok"] and prepared["records"][0]["island_id"] == "one", "approved copy has island id")
	check(records == original and prepared["records"][0]["current_level"] == 7 and prepared["records"][0]["extra"]["gold"] == 25, "original and other fields preserved")
	prepared["records"][0]["extra"]["gold"] = 999
	check(records == original, "nested records are deep copied")
	var active: Array = records.duplicate(true)
	active[0]["stored_gold"] = 15
	active[0]["upgrade_time_remaining"] = 14.5
	var refreshed: Dictionary = Draft.rebase_volatile(active, islands, draft)
	check(not refreshed.is_empty() and Draft.prepare_copy(active, islands, refreshed, true)["ok"], "timer and income can update while reviewing")
	var moved: Array = records.duplicate(true)
	moved[0]["grid_x"] = 6
	check(Draft.rebase_volatile(moved, islands, draft).is_empty(), "position changes require fresh approval")
	var changed: Array = records.duplicate(true)
	changed[0]["current_level"] = 8
	check(Draft.prepare_copy(changed, islands, draft, true)["reason"] == "stale_draft", "changed save rejects draft")
	var new_islands: Array = islands.duplicate(true)
	new_islands[0]["size"] = Vector2i(5, 5)
	check(Draft.prepare_copy(records, new_islands, draft, true)["reason"] == "stale_draft", "changed layout rejects draft")
	var tampered: Dictionary = draft.duplicate(true)
	tampered["proposal"]["proposals"][0]["cell"] = Vector2i(3, 3)
	check(Draft.prepare_copy(records, islands, tampered, true)["reason"] == "modified_proposal", "modified destination rejected")
	quit(1 if failures else 0)
