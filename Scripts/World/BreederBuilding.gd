extends Building
## Two-parent station with save-backed transactions and visual-only reveal data.
## Target-PC save and visual tests remain necessary; see Breeder_Plan.md.
const Transaction = preload("res://Scripts/World/BreederTransaction.gd")
const Outcome = preload("res://Scripts/World/BreederOutcomeRules.gd")
const Balance = preload("res://Scripts/World/BreederBalance.gd")
const BETTER_OFFER_GEMS := 50 # Provisional until economy tuning.
const Visuals = preload("res://Scripts/Mutants/MutantVisuals.gd")

signal breeding_state_changed()
var breeding_state: Variant = {}
var _breeding_read_only := false
@onready var _parent_display: Node = get_node_or_null("MutantDisplay")

func _ready() -> void:
	super._ready()
	if GameManager and not GameManager.mutants_inventory_changed.is_connected(_refresh_parents):
		GameManager.mutants_inventory_changed.connect(_refresh_parents)
	_refresh_parents()

func _whole(value: Variant) -> bool:
	if not value is int and not value is float:
		return false
	var n: float = float(value)
	return is_finite(n) and n == floor(n) and n >= 0.0 and n <= 1000000000000.0

func _valid_state(raw: Variant) -> bool:
	if not raw is Dictionary:
		return false
	if raw.is_empty():
		return true
	var ids: Variant = raw.get("parent_uids")
	var start: Variant = raw.get("started_at")
	var duration: Variant = raw.get("duration")
	var outcome: Variant = raw.get("outcome_id")
	if not ids is Array or ids.size() != 2 or not ids[0] is String or not ids[1] is String:
		return false
	if ids[0].is_empty() or ids[1].is_empty() or ids[0] == ids[1]:
		return false
	return _whole(start) and _whole(duration) and int(start) > 0 and int(duration) > 0 and int(duration) <= 1000000000000 - int(start) and outcome is String and not outcome.is_empty()

func serialize_building() -> Dictionary:
	var state: Dictionary = super.serialize_building()
	state["breeding_state"] = breeding_state.duplicate(true) if breeding_state is Dictionary or breeding_state is Array else breeding_state
	return state

func apply_saved_state(state: Dictionary) -> void:
	var raw: Variant = state.get("breeding_state", {})
	breeding_state = raw.duplicate(true) if raw is Dictionary or raw is Array else raw
	_breeding_read_only = not _valid_state(breeding_state)
	super.apply_saved_state(state)
	_refresh_parents()

func is_breeding_active() -> bool:
	if _breeding_read_only or not breeding_state is Dictionary or breeding_state.is_empty() or is_ghost:
		return false
	var now: int = int(Time.get_unix_time_from_system())
	return now >= int(breeding_state.started_at) and now < int(breeding_state.started_at) + int(breeding_state.duration)

func breeding_time_remaining() -> int:
	if _breeding_read_only or not breeding_state is Dictionary or breeding_state.is_empty():
		return 0
	var now: int = int(Time.get_unix_time_from_system())
	return maxi(0, int(breeding_state.started_at) + int(breeding_state.duration) - now)

func _refresh_parents() -> void:
	if not _parent_display or not _parent_display.has_method("set_parent_snapshots"):
		return
	if _breeding_read_only or not breeding_state is Dictionary or breeding_state.is_empty() or not GameManager:
		_parent_display.call("set_parent_snapshots", [])
		return
	var parents: Array = []
	for uid in breeding_state.parent_uids:
		var matches: Array = []
		for mutant in GameManager.owned_mutants:
			if mutant is Dictionary and mutant.get("uid") == uid:
				matches.append(mutant)
		if matches.size() != 1:
			_parent_display.call("set_parent_snapshots", [])
			return
		parents.append(matches[0])
	_parent_display.call("set_parent_snapshots", parents)

## Uncommitted visual preview only. It is discarded when the view closes and
## never alters an active/finished-unclaimed job or serialized building state.
func preview_parent_uids(ids: Array) -> void:
	if _breeding_read_only or not breeding_state is Dictionary or not breeding_state.is_empty() or not _parent_display or not GameManager:
		return
	if ids.size() != 2:
		_parent_display.call("set_parent_snapshots", [])
		return
	var parents: Array = [{}, {}]
	for slot in range(2):
		if not ids[slot] is String or ids[slot].is_empty():
			continue
		var matches: Array = []
		for mutant in GameManager.owned_mutants:
			if mutant is Dictionary and mutant.get("uid") == ids[slot]:
				matches.append(mutant)
		if matches.size() == 1:
			parents[slot] = matches[0].duplicate(true)
	_parent_display.call("set_parent_snapshots", parents)

func start_timed_upgrade() -> bool:
	if _breeding_read_only or not breeding_state is Dictionary or not breeding_state.is_empty():
		if GameManager:
			GameManager.purchase_failed.emit("Collect or cancel breeding before upgrading the station.")
		return false
	return super.start_timed_upgrade()

func _breeder_available() -> bool:
	if _breeding_read_only or is_ghost or not is_inside_tree() or not GameManager or not SaveManager or is_upgrading:
		return false
	var manager: Variant = _building_manager()
	return manager != null and not manager.is_placing and not manager.is_moving and not SaveManager._island_transition_in_progress

## One save captures the station and copied roster/inventory, matching existing
## LarvaMachine rollback behavior. It is NOT an atomic filesystem transaction.
func _commit(result: Dictionary) -> Dictionary:
	if not result.get("ok", false):
		return result
	var old_state: Variant = breeding_state.duplicate(true)
	var old_roster: Array = GameManager.owned_mutants.duplicate(true)
	var old_inventory: Dictionary = GameManager.inventory.duplicate(true)
	breeding_state = result.station.duplicate(true)
	if result.has("roster"):
		GameManager.owned_mutants = result.roster.duplicate(true)
	if result.has("inventory"):
		GameManager.inventory = result.inventory.duplicate(true)
	if not SaveManager.save_game():
		breeding_state = old_state
		GameManager.owned_mutants = old_roster
		GameManager.inventory = old_inventory
		GameManager.sync_placed_buildings_snapshot()
		return {"ok": false, "reason": "save_failed"}
	_refresh_parents()
	GameManager.mutants_inventory_changed.emit()
	if result.has("inventory"):
		GameManager.inventory_changed.emit()
	breeding_state_changed.emit()
	return {"ok": true, "primary_written": SaveManager._last_primary_write_ok, "item_id": result.get("item_id", ""), "remaining": result.get("remaining", -1)}

## Preview only: no RNG and no mutation. Exposes effective weights after empty
## gene-incompatible rarity tiers are removed. The UI must display these odds.
func preview_breeding_odds(first_uid: String, second_uid: String) -> Dictionary:
	if not _breeder_available() or not breeding_state is Dictionary or not breeding_state.is_empty():
		return {"ok": false, "reason": "station_unavailable"}
	var busy: Dictionary = GameManager.get_breeder_busy_uids()
	if not busy.ok:
		return busy
	var indices: Array = Transaction._parent_indices(GameManager.owned_mutants, first_uid, second_uid)
	if indices.size() != 2 or first_uid.is_empty() or second_uid.is_empty() or first_uid == second_uid:
		return {"ok": false, "reason": "parents_missing_or_ambiguous"}
	var first: Dictionary = GameManager.owned_mutants[indices[0]]
	var second: Dictionary = GameManager.owned_mutants[indices[1]]
	# Reuse the same input validation as the actual start before any roll.
	var ready: Dictionary = Transaction.start({}, GameManager.owned_mutants, first_uid, second_uid, busy.uids, "preview", int(Time.get_unix_time_from_system()), Balance.duration(current_level))
	if not ready.ok:
		return ready
	var ids: Array = []
	for candidate in GameManager.mutant_catalog.keys():
		if candidate is String and Visuals.resolve(candidate) != "Unrigged":
			ids.append(candidate)
	var candidates: Dictionary = Outcome.candidates(first, second, GameManager.mutant_catalog, ids)
	if not candidates.ok:
		return candidates
	var calculated: Dictionary = Outcome.effective_weights(candidates.buckets, Balance.weights(current_level))
	if not calculated.ok:
		return calculated
	return {"ok": true, "buckets": candidates.buckets, "weights": calculated.weights, "total": calculated.total, "duration": Balance.duration(current_level)}

## Pick once, then commit the chosen ID as part of the started station state.
## No result is rerolled on cancel, claim, scene reload or reveal. A failed
## start makes no purchase/roster/inventory change; save durability is limited
## by SaveManager's existing non-atomic primary and backup writes.
func start_breeding(first_uid: String, second_uid: String) -> Dictionary:
	var preview: Dictionary = preview_breeding_odds(first_uid, second_uid)
	if not preview.ok:
		return preview
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var rarity_roll: int = rng.randi_range(0, int(preview.total) - 1)
	var probe: Dictionary = Outcome.select(preview.buckets, preview.weights, rarity_roll, 0)
	if not probe.ok:
		return probe
	var tier: Array = preview.buckets[probe.rarity]
	var chosen: Dictionary = Outcome.select(preview.buckets, preview.weights, rarity_roll, rng.randi_range(0, tier.size() - 1))
	if not chosen.ok:
		return chosen
	return start_preselected(first_uid, second_uid, [], str(chosen.id))

## Defend against other breeder instances even if a caller supplies stale busy
## information. Do not silently ignore malformed active station metadata.
func _other_busy_uids() -> Dictionary:
	var busy: Array = []
	for other in GameManager.placed_buildings:
		if not is_instance_valid(other) or other == self or other.is_ghost or other.building_name != "Breeder":
			continue
		if not other.has_method("is_breeding_active"):
			return {"ok": false, "reason": "invalid_other_station"}
		var raw: Variant = other.get("breeding_state")
		if not _valid_state(raw):
			return {"ok": false, "reason": "invalid_other_station"}
		if not raw.is_empty():
			busy.append_array(raw.parent_uids)
	return {"ok": true, "uids": busy}

## Internal entry point only. Enforces gene compatibility and live busy checks,
## but the caller must still draw using the approved effective rarity odds.
func start_preselected(first_uid: String, second_uid: String, busy_uids: Array, outcome_id: String) -> Dictionary:
	if not _breeder_available():
		return {"ok": false, "reason": "station_unavailable"}
	if not breeding_state is Dictionary or not breeding_state.is_empty():
		return {"ok": false, "reason": "station_busy"}
	var busy_check: Dictionary = _other_busy_uids()
	if not busy_check.ok:
		return busy_check
	var global_busy: Dictionary = GameManager.get_breeder_busy_uids()
	if not global_busy.ok:
		return global_busy
	var combined_busy: Array = busy_uids.duplicate()
	combined_busy.append_array(busy_check.uids)
	combined_busy.append_array(global_busy.uids)
	var parents: Array = Transaction._parent_indices(GameManager.owned_mutants, first_uid, second_uid)
	if parents.size() != 2:
		return {"ok": false, "reason": "parents_missing_or_ambiguous"}
	# Use only known, visually supported current catalog mutants as offspring.
	if Visuals.resolve(outcome_id) == "Unrigged":
		return {"ok": false, "reason": "unknown_outcome"}
	var eligible: Dictionary = Outcome.candidates(GameManager.owned_mutants[parents[0]], GameManager.owned_mutants[parents[1]], GameManager.mutant_catalog, [outcome_id])
	if not eligible.ok:
		return eligible
	var found := false
	for rarity in Outcome.RARITIES:
		if outcome_id in eligible.buckets[rarity]:
			found = true
	if not found:
		return {"ok": false, "reason": "incompatible_outcome"}
	var duration: int = Balance.duration(current_level)
	var result: Dictionary = Transaction.start(breeding_state, GameManager.owned_mutants, first_uid, second_uid, combined_busy, outcome_id, int(Time.get_unix_time_from_system()), duration)
	if result.get("ok", false):
		# Draw the exact, strictly higher-rarity alternative once at start and
		# persist it with the job. Reopening the offer must never reroll it.
		var all_ids: Array = []
		for candidate in GameManager.mutant_catalog.keys():
			if candidate is String and Visuals.resolve(candidate) != "Unrigged":
				all_ids.append(candidate)
		var options: Dictionary = Outcome.candidates(GameManager.owned_mutants[parents[0]], GameManager.owned_mutants[parents[1]], GameManager.mutant_catalog, all_ids)
		var rarity: String = str(GameManager.mutant_catalog[outcome_id].get("rarity", ""))
		var rank: int = Outcome.RARITIES.find(rarity)
		if options.get("ok", false) and rank >= 0:
			for index in range(rank + 1, Outcome.RARITIES.size()):
				var bucket: Array = options.buckets[Outcome.RARITIES[index]]
				if not bucket.is_empty():
					var rng := RandomNumberGenerator.new()
					rng.randomize()
					result.station["better_offer_id"] = bucket[rng.randi_range(0, bucket.size() - 1)]
					break
	return _commit(result)

## The offer replaces the pending outcome; payment and replacement are saved
## together. If subsequent collection fails, the purchased outcome remains.
func buy_better_offer() -> Dictionary:
	if not _breeder_available() or not breeding_state is Dictionary or breeding_state.is_empty() or breeding_time_remaining() > 0:
		return {"ok": false, "reason": "station_unavailable"}
	var offer: Variant = breeding_state.get("better_offer_id", "")
	if not offer is String or offer.is_empty() or not GameManager.mutant_catalog.has(offer):
		return {"ok": false, "reason": "offer_unavailable"}
	var base: Dictionary = GameManager.mutant_catalog.get(str(breeding_state.get("outcome_id", "")), {})
	var better: Dictionary = GameManager.mutant_catalog[offer]
	var base_rank: int = Outcome.RARITIES.find(str(base.get("rarity", "")))
	var better_rank: int = Outcome.RARITIES.find(str(better.get("rarity", "")))
	if base_rank < 0 or better_rank <= base_rank or GameManager.premium_gems < BETTER_OFFER_GEMS:
		return {"ok": false, "reason": "invalid_offer_or_insufficient_gems"}
	# Validate the same parent/clock/DNA/inventory conditions as collection.
	var next_state: Dictionary = breeding_state.duplicate(true)
	next_state["outcome_id"] = offer
	next_state.erase("better_offer_id")
	var check: Dictionary = Transaction.complete(next_state, GameManager.owned_mutants, GameManager.inventory, GameManager.mutant_catalog, int(Time.get_unix_time_from_system()))
	if not check.get("ok", false):
		return check
	var old: Dictionary = breeding_state.duplicate(true)
	var gems: int = GameManager.premium_gems
	breeding_state = next_state
	GameManager.premium_gems -= BETTER_OFFER_GEMS
	if not SaveManager.save_game():
		breeding_state = old
		GameManager.premium_gems = gems
		GameManager.sync_placed_buildings_snapshot()
		return {"ok": false, "reason": "save_failed"}
	GameManager.gems_changed.emit(GameManager.premium_gems)
	breeding_state_changed.emit()
	return {"ok": true, "primary_written": SaveManager._last_primary_write_ok}

func cancel_breeding() -> Dictionary:
	if not _breeder_available() or not breeding_state is Dictionary:
		return {"ok": false, "reason": "station_unavailable"}
	return _commit(Transaction.cancel(breeding_state, GameManager.owned_mutants, int(Time.get_unix_time_from_system())))

func collect_breeding() -> Dictionary:
	if not _breeder_available() or not breeding_state is Dictionary:
		return {"ok": false, "reason": "station_unavailable"}
	var result: Dictionary = Transaction.complete(breeding_state, GameManager.owned_mutants, GameManager.inventory, GameManager.mutant_catalog, int(Time.get_unix_time_from_system()))
	if not result.get("ok", false):
		return result
	# Capture immutable reveal data before commit clears the station. Revealing
	# never decides the outcome or awards any extra inventory.
	var ids: Array = breeding_state.parent_uids
	var indices: Array = Transaction._parent_indices(GameManager.owned_mutants, ids[0], ids[1])
	if indices.size() != 2:
		return {"ok": false, "reason": "parents_missing_or_ambiguous"}
	var parents: Array = [GameManager.owned_mutants[indices[0]].duplicate(true), GameManager.owned_mutants[indices[1]].duplicate(true)]
	var outcome: Dictionary = GameManager.mutant_catalog[breeding_state.outcome_id].duplicate(true)
	var is_new := true
	for owned in GameManager.owned_mutants:
		if owned is Dictionary and str(owned.get("template_id", owned.get("id", ""))) == str(outcome.get("id", "")):
			is_new = false
			break
	var committed: Dictionary = _commit(result)
	if committed.get("ok", false):
		committed["reveal_parents"] = parents
		committed["reveal_outcome"] = outcome
		committed["reveal_is_new"] = is_new
	return committed

func _initialize_economy_defaults() -> void:
	building_data["income"] = 0
	max_storage = 0
	vault_capacity_bonus = 0
	style_bonus = 0

func _apply_footprint_scale() -> void:
	if not sprite or not sprite.texture:
		return
	var image: Image = sprite.texture.get_image()
	if not image:
		return
	var bounds: Rect2i = image.get_used_rect()
	if bounds.size.x <= 0 or bounds.size.y <= 0:
		return
	var manager: Variant = _building_manager()
	var tile_width := 64.0
	var tile_height := 32.0
	if manager and manager.world_map:
		tile_width = manager.world_map.tile_width
		tile_height = manager.world_map.tile_height
	# Fit occupied artwork proportionally, not its transparent margins.
	var width: float = tile_width * float(grid_size.x)
	var height: float = tile_height * float(grid_size.y)
	var factor: float = minf(width / float(bounds.size.x), height * 1.8 / float(bounds.size.y))
	sprite.scale = Vector2.ONE * factor

func _recalculate_sprite_offset() -> void:
	if not sprite or not sprite.texture:
		return
	var image: Image = sprite.texture.get_image()
	if not image:
		return
	var bounds: Rect2i = image.get_used_rect()
	var center := Vector2(sprite.texture.get_size()) * 0.5
	var bounds_center_x: float = float(bounds.position.x) + float(bounds.size.x) * 0.5
	sprite.offset = Vector2(center.x - bounds_center_x, center.y - float(bounds.end.y))
