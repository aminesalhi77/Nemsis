extends Node
## Bridge between the selection view and a live, explicitly attached station.
## The station revalidates every mutation and commits before presenting results.
const RevealScene: PackedScene = preload("res://Scenes/UI/BreederReveal.tscn")
var _view: Variant
var _station: Variant
var _selection: Array[String] = ["", ""]
var _was_active := false
var _refreshing := false
var _tick := 0.0
# Only emit completion on a real observed waiting-to-ready transition.
var _last_remaining: int = -1
var _last_progress_bucket: int = -1
var _confirmation: ConfirmationDialog
var _last_message := ""
var _offer_dialog: ConfirmationDialog

func _ready() -> void:
	_view = get_parent()
	if not _view:
		return
	_view.parents_changed.connect(_on_parents_changed)
	_view.start_requested.connect(_on_start)
	_view.cancel_requested.connect(_confirm_cancel)
	_view.collect_requested.connect(_on_collect)
	_confirmation = ConfirmationDialog.new()
	_confirmation.title = "Cancel breeding?"
	_confirmation.dialog_text = "Both parents lose DNA in proportion to the time already spent. No larva is awarded."
	_confirmation.confirmed.connect(_on_cancel)
	add_child(_confirmation)
	if GameManager and not GameManager.mutants_inventory_changed.is_connected(_refresh):
		GameManager.mutants_inventory_changed.connect(_refresh)
	_refresh()

func _exit_tree() -> void:
	if is_instance_valid(_station) and _station.has_method("preview_parent_uids"):
		_station.call("preview_parent_uids", [])

func attach_station(station: Node) -> bool:
	if not is_instance_valid(station) or not station.has_method("preview_breeding_odds") or not station.has_method("collect_breeding"):
		return false
	if is_instance_valid(_station) and _station.is_connected("breeding_state_changed", _refresh):
		_station.disconnect("breeding_state_changed", _refresh)
	_station = station
	var sprite: Sprite2D = station.get_node_or_null("Sprite2D") as Sprite2D
	if sprite and _view:
		_view.set_station_texture(sprite.texture, int(_station.get("current_level")))
	if not _station.is_connected("breeding_state_changed", _refresh):
		_station.connect("breeding_state_changed", _refresh)
	_selection = ["", ""]
	_was_active = false
	_last_remaining = -1
	_last_progress_bucket = -1
	_refresh()
	return true

func _process(delta: float) -> void:
	if not is_instance_valid(_station) or not _view or not _view.is_visible_in_tree():
		return
	_tick += maxf(0.0, delta)
	if _tick >= 1.0:
		_tick = fmod(_tick, 1.0)
		_refresh_status()

func _refresh() -> void:
	if _refreshing or not _view or not is_instance_valid(_view):
		return
	_refreshing = true
	if not is_instance_valid(_station) or not GameManager:
		_view.set_operation("unavailable", "Breeder is unavailable.", false, false)
		_refreshing = false
		return
	var busy: Dictionary = GameManager.get_breeder_busy_uids()
	if not busy.get("ok", false):
		_view.set_operation("unavailable", "Breeding state needs review before use.", false, false)
		_refreshing = false
		return
	_view.set_roster_snapshot(GameManager.owned_mutants, busy.uids)
	if not _was_active:
		_selection = _view.selected_uids()
	var raw: Variant = _station.get("breeding_state")
	var active: bool = raw is Dictionary and not raw.is_empty() and not bool(_station.get("_breeding_read_only"))
	if active:
		_view.set_active_parents(raw.parent_uids)
	elif _was_active:
		_selection = ["", ""]
		_view.set_active_parents([])
	_was_active = active
	if not active and _station.has_method("preview_parent_uids"):
		_station.call("preview_parent_uids", _selection)
	_refresh_status()
	_refreshing = false

func _on_parents_changed(first: String, second: String) -> void:
	if _refreshing:
		return
	_selection = [first, second]
	if is_instance_valid(_station) and _station.has_method("preview_parent_uids"):
		_station.call("preview_parent_uids", _selection)
	_last_message = ""
	_refresh_status()

func _refresh_status() -> void:
	if not _view or not is_instance_valid(_station):
		return
	var sprite: Sprite2D = _station.get_node_or_null("Sprite2D") as Sprite2D
	if sprite:
		_view.set_station_texture(sprite.texture, int(_station.get("current_level")))
	if bool(_station.get("_breeding_read_only")):
		_view.set_operation("unavailable", "Saved breeder data is invalid; breeding is disabled.", false, false)
		return
	var raw: Variant = _station.get("breeding_state")
	if not raw is Dictionary:
		_view.set_operation("unavailable", "Saved breeder data is invalid; breeding is disabled.", false, false)
		return
	if not raw.is_empty():
		var remaining: int = int(_station.call("breeding_time_remaining"))
		if remaining > 0 and _last_remaining < 0:
			_view.play_breeding_accent(2) # Opened while incubating.
		elif remaining == 0 and _last_remaining > 0:
			_view.play_breeding_accent(9) # Observed completion, not a claim.
		_last_remaining = remaining
		# A brief cue only on an observed quarter milestone; opening mid-job
		# establishes a baseline and never invents a completed transition.
		var duration: int = int(raw.get("duration", 0))
		if duration > 0 and remaining > 0:
			var bucket: int = clampi(int(floor((1.0 - clampf(float(remaining) / float(duration), 0.0, 1.0)) * 4.0)), 0, 3)
			if _last_progress_bucket >= 0 and bucket > _last_progress_bucket:
				_view.play_breeding_accent(4)
			_last_progress_bucket = bucket
		if remaining > 0:
			var message: String = "Breeding · %s remaining. Cancellation costs DNA based on elapsed time." % Building.format_seconds(remaining)
			if not _last_message.is_empty():
				message += "\n" + _last_message
			_view.set_operation("waiting", message, false, true)
		else:
			var message: String = "Ready to collect. Both parents return to 0% DNA."
			if not _last_message.is_empty():
				message += "\n" + _last_message
			_view.set_operation("collect", message, true, false)
		return
	_last_remaining = -1
	_last_progress_bucket = -1
	if _selection[0].is_empty() or _selection[1].is_empty():
		_view.set_operation("unavailable", _last_message if not _last_message.is_empty() else "Choose two different mutants with 100% DNA.", false, false)
		return
	var preview: Dictionary = _station.call("preview_breeding_odds", _selection[0], _selection[1])
	if not preview.get("ok", false):
		_view.set_operation("unavailable", "Cannot start: %s" % str(preview.get("reason", "unavailable")), false, false)
		return
	var labels := PackedStringArray()
	for rarity in ["Common", "Rare", "Epic", "Legendary"]:
		var weight: int = int(preview.weights.get(rarity, 0))
		labels.append("%s %.1f%%" % [rarity, 100.0 * float(weight) / float(preview.total)])
	var message := "Provisional odds: " + " · ".join(labels) + "\nDuration: " + Building.format_seconds(int(preview.duration))
	if not _last_message.is_empty():
		message += "\n" + _last_message
	_view.set_operation("start", message, true, false)

func _on_start(first: String, second: String) -> void:
	if not is_instance_valid(_station):
		return
	var result: Dictionary = _station.call("start_breeding", first, second)
	if result.get("ok", false):
		_view.play_breeding_accent(3)
		_view.play_breeding_accent(0, "LibraryParentTransferAccent")
	_last_message = "Could not start: %s" % str(result.get("reason", "unknown")) if not result.get("ok", false) else ""
	if result.get("ok", false) and not result.get("primary_written", false):
		_last_message = "Warning: only the backup save was written."
	_refresh()

func _confirm_cancel() -> void:
	if _confirmation:
		_confirmation.popup_centered()

func _on_cancel() -> void:
	if not is_instance_valid(_station):
		return
	var result: Dictionary = _station.call("cancel_breeding")
	if result.get("ok", false):
		_view.play_breeding_accent(5)
		preload("res://Scripts/UI/VFXOneShot.gd").screen_accent(_view as Control, "confirmation", 2)
	_last_message = "Could not cancel: %s" % str(result.get("reason", "unknown")) if not result.get("ok", false) else "Cancelled; parents retain %d%% DNA." % int(result.get("remaining", 0))
	_refresh()

func _on_collect() -> void:
	if not is_instance_valid(_station):
		return
	var raw: Variant = _station.get("breeding_state")
	if raw is Dictionary and not str(raw.get("better_offer_id", "")).is_empty():
		_show_better_offer(str(raw.better_offer_id))
		return
	_claim_original()

func _show_better_offer(identity: String) -> void:
	if is_instance_valid(_offer_dialog):
		return
	var template: Dictionary = GameManager.mutant_catalog.get(identity, {})
	if template.is_empty():
		_last_message = "Better offer unavailable; keep original result."
		_claim_original()
		return
	_offer_dialog = ConfirmationDialog.new()
	_offer_dialog.title = "Better mutant offer"
	_offer_dialog.dialog_text = "Choose one: buy this fixed higher-rarity larva for 50 gems, or keep your original result. Price is provisional."
	_offer_dialog.ok_button_text = "BUY FOR 50 GEMS"
	_offer_dialog.cancel_button_text = "KEEP ORIGINAL"
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(260, 340)
	var helper: Variant = RevealScene.instantiate()
	var larva := TextureRect.new()
	larva.texture = helper._larva_texture(identity)
	larva.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	larva.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	larva.custom_minimum_size = Vector2(240, 120)
	column.add_child(larva)
	var silhouette := TextureRect.new()
	silhouette.texture = helper._portrait_texture(template)
	silhouette.modulate = Color(0, 0, 0, 1)
	silhouette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	silhouette.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	silhouette.custom_minimum_size = Vector2(240, 180)
	column.add_child(silhouette)
	var rarity := Label.new()
	rarity.text = "%s MUTANT · 50 GEMS" % str(template.get("rarity", "Unknown")).to_upper()
	rarity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(rarity)
	helper.free()
	_offer_dialog.add_child(column)
	_offer_dialog.confirmed.connect(_buy_better_and_collect)
	_offer_dialog.canceled.connect(_keep_original_and_collect)
	_offer_dialog.close_requested.connect(_close_offer)
	_view.add_child(_offer_dialog)
	_offer_dialog.popup_centered()

func _close_offer() -> void:
	if is_instance_valid(_offer_dialog):
		_offer_dialog.queue_free()
	_offer_dialog = null

func _keep_original_and_collect() -> void:
	_close_offer()
	_claim_original()

func _buy_better_and_collect() -> void:
	_close_offer()
	if not is_instance_valid(_station):
		return
	var paid: Dictionary = _station.call("buy_better_offer")
	if not paid.get("ok", false):
		_last_message = "Could not purchase offer: %s" % str(paid.get("reason", "unavailable"))
		_refresh()
		return
	if not paid.get("primary_written", false):
		GameManager.purchase_failed.emit("Warning: better offer saved to backup only.")
	_claim_original()

func _claim_original() -> void:
	if not is_instance_valid(_station):
		return
	var result: Dictionary = _station.call("collect_breeding")
	if not result.get("ok", false):
		_last_message = "Could not collect: %s" % str(result.get("reason", "unknown"))
		_refresh()
		return
	_last_message = "Larva collected." if result.get("primary_written", false) else "Warning: larva recorded in backup only."
	_refresh()
	var parents: Variant = result.get("reveal_parents")
	var outcome: Variant = result.get("reveal_outcome")
	if not parents is Array or parents.size() != 2 or not outcome is Dictionary:
		return
	var reveal: Variant = RevealScene.instantiate()
	if not reveal.call("configure", parents[0], parents[1], outcome, bool(result.get("reveal_is_new", false))):
		reveal.queue_free()
		return
	reveal.dismissed.connect(reveal.queue_free)
	_view.add_child(reveal)
