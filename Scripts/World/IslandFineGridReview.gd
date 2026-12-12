extends RefCounted
## Read-only conversion review. No UI, save writes, scene transitions or moves.
const Draft = preload("res://Scripts/World/IslandFineGridDraft.gd")
const Expansion = preload("res://Scripts/World/IslandFineGridExpansion.gd")
const Preflight = preload("res://Scripts/World/IslandMigrationPreflight.gd")

static func create(records: Array, old_islands: Array) -> Dictionary:
	var old_check: Dictionary = Preflight.inspect_island_save(records, old_islands, "floating_islands_v1")
	if not old_check.get("ok", false):
		return {"ok": false, "reason": "old_" + str(old_check.get("reason", "invalid"))}
	var draft: Dictionary = Draft.prepare(records, old_islands)
	if not draft.get("ok", false):
		return {"ok": false, "reason": "draft_" + str(draft.get("reason", "invalid"))}
	var target: Array = Expansion.extend(draft["islands"])
	if target.is_empty():
		return {"ok": false, "reason": "invalid_target_layout"}
	var new_check: Dictionary = Preflight.inspect_island_save(draft["records"], target, "floating_islands_v2")
	if not new_check.get("ok", false):
		return {"ok": false, "reason": "new_" + str(new_check.get("reason", "invalid"))}
	return {"ok": true, "reason": "", "records_snapshot": records.duplicate(true),
		"old_islands": old_islands.duplicate(true), "new_islands": target,
		"converted": draft["records"]}

## Refresh timers and generated income only. Any other change, including a
## move, growth, scene change, layout edit or modified preview, rejects review.
static func confirm_copy(review: Dictionary, records: Array, old_islands: Array, approved: bool) -> Dictionary:
	if not approved:
		return {"ok": false, "reason": "approval_required"}
	if not review.get("ok", false) or not review.has("records_snapshot") or not review.has("old_islands") or not review.has("new_islands") or not review.has("converted"):
		return {"ok": false, "reason": "invalid_review"}
	if review["old_islands"] != old_islands or not _same_except_volatile(review["records_snapshot"], records):
		return {"ok": false, "reason": "stale_review"}
	# Verify the original preview was not changed, then recompute from current
	# records so updated timers/resources survive without trusting UI data.
	var original: Dictionary = create(review["records_snapshot"], old_islands)
	if not original.get("ok", false) or original["converted"] != review["converted"] or original["new_islands"] != review["new_islands"]:
		return {"ok": false, "reason": "modified_review"}
	var fresh: Dictionary = create(records, old_islands)
	if not fresh.get("ok", false) or not _same_except_volatile(original["converted"], fresh["converted"]):
		return {"ok": false, "reason": "stale_conversion"}
	return {"ok": true, "reason": "", "records": fresh["converted"].duplicate(true)}

static func _same_except_volatile(before: Variant, after: Variant) -> bool:
	if not before is Array or not after is Array or before.size() != after.size():
		return false
	for index in range(before.size()):
		if not before[index] is Dictionary or not after[index] is Dictionary:
			return false
		var left: Dictionary = before[index].duplicate(true)
		var right: Dictionary = after[index].duplicate(true)
		for key: String in ["stored_gold", "upgrade_time_remaining"]:
			left.erase(key)
			right.erase(key)
		if left != right:
			return false
	return true
