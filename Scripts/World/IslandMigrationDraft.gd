extends RefCounted
## Pure draft preparation. This script never opens or writes a player save.
const Proposal = preload("res://Scripts/World/IslandSaveProposal.gd")

## Capture the exact inputs that were reviewed; proposal may be incomplete.
static func create(records: Array, islands: Array) -> Dictionary:
	return {
		"records_snapshot": records.duplicate(true),
		"islands_snapshot": islands.duplicate(true),
		"proposal": Proposal.propose(records, islands)
	}

## `approved` must be supplied only after a future UI presents the relocation.
## This returns copies for inspection, not a save file or a committed migration.
static func prepare_copy(records: Array, islands: Array, draft: Dictionary, approved: bool) -> Dictionary:
	if not approved:
		return {"ok": false, "reason": "approval_required", "records": []}
	if not draft.has("records_snapshot") or not draft.has("islands_snapshot") or not draft.has("proposal"):
		return {"ok": false, "reason": "invalid_draft", "records": []}
	if draft["records_snapshot"] != records or draft["islands_snapshot"] != islands:
		return {"ok": false, "reason": "stale_draft", "records": []}
	var recomputed: Dictionary = Proposal.propose(records, islands)
	if not recomputed.get("complete", false):
		return {"ok": false, "reason": "incomplete_proposal", "records": []}
	if recomputed != draft["proposal"]:
		return {"ok": false, "reason": "modified_proposal", "records": []}
	var copies: Array = records.duplicate(true)
	for destination: Dictionary in recomputed["proposals"]:
		var index: int = destination["record_index"]
		var cell: Vector2i = destination["cell"]
		var building: Dictionary = copies[index]
		building["island_id"] = destination["island_id"]
		building["grid_x"] = cell.x
		building["grid_y"] = cell.y
	return {"ok": true, "reason": "", "records": copies}

## Income and in-progress timers can change while the player reads the dialog.
## Rebase only those fields, and only when the exact proposed destinations and
## every other building/layout field remain unchanged. No save is touched.
static func rebase_volatile(records: Array, islands: Array, draft: Dictionary) -> Dictionary:
	if not draft.has("records_snapshot") or not draft.has("islands_snapshot") or not draft.has("proposal"):
		return {}
	if draft["islands_snapshot"] != islands:
		return {}
	var old_records: Variant = draft["records_snapshot"]
	if not old_records is Array or old_records.size() != records.size():
		return {}
	for index in range(records.size()):
		if not old_records[index] is Dictionary or not records[index] is Dictionary:
			return {}
		var old: Dictionary = old_records[index].duplicate(true)
		var current: Dictionary = records[index].duplicate(true)
		for key in ["stored_gold", "upgrade_time_remaining"]:
			old.erase(key)
			current.erase(key)
		if old != current:
			return {}
	var fresh: Dictionary = create(records, islands)
	if fresh["proposal"] != draft["proposal"]:
		return {}
	return fresh
