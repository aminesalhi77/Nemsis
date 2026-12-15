extends Node

const GAME_DATA_PATH: String = "res://Data/game_data.json"
const MUTANTS_DATA_PATH: String = "res://Data/mutants.json"
const CURSOR_GAUNTLET_PATH: String = "res://Assets/UI/cursor_gauntlet.png"
const NativeGameRequirement = preload("res://Scripts/World/NativeGameRequirement.gd")
const NativeStardustRequirement = preload("res://Scripts/World/NativeStardustRequirement.gd")

var main_menu_scene: PackedScene = preload("res://Scenes/UI/MainMenu.tscn")
var base_scene: PackedScene = preload("res://Scenes/worldmap.tscn")
var combat_scene: PackedScene = preload("res://Scenes/combat_scene.tscn")
var loading_screen_scene: PackedScene = preload("res://Scenes/UI/LoadingScreen.tscn")
var title_splash_scene: PackedScene = preload("res://Scenes/UI/TitleSplash.tscn")

var current_scene: Node = null
var game_data: Dictionary = {}
var mutants_pool: Array = []
var _is_transitioning: bool = false
var _squad_selector: SquadSelectUI
var _native_failure_details: String = ""

func _ready() -> void:
	# Block the normal game before the menu or any world can modify a save.
	# Developer scenes such as the VFX lab are intentionally separate entrypoints.
	var native_result := NativeGameRequirement.probe()
	if not native_result.get("ok", false):
		_native_failure_details = NativeStardustRequirement.describe_failure(native_result)
		if SaveManager:
			SaveManager._island_transition_in_progress = true
		push_error(NativeGameRequirement.MESSAGE + "\n" + _native_failure_details)
		call_deferred("_native_game_unavailable")
		return
	_setup_custom_gauntlet_cursor()
	_load_game_data()
	_load_mutants_data()
	go_to_main_menu(false)
	_play_title_splash_once()

func _native_game_unavailable() -> void:
	OS.alert(NativeGameRequirement.MESSAGE + "\n\n" + _native_failure_details, "Native game library required")
	get_tree().quit(1)

## Opening beat: two teams squared up across the arena. The menu is already
## built underneath, so the splash only has to fade out — the player never sees
## a black frame between the two.
func _play_title_splash_once() -> void:
	if not title_splash_scene:
		return
	var splash: TitleSplash = title_splash_scene.instantiate() as TitleSplash
	if splash == null:
		return
	# Drawn above the menu (a Control, so it sorts by z_index, not CanvasLayer).
	splash.z_index = 90
	add_child(splash)
	splash.play(2.6)

func _setup_custom_gauntlet_cursor() -> void:
	if not ResourceLoader.exists(CURSOR_GAUNTLET_PATH):
		return
	var raw_tex: Texture2D = load(CURSOR_GAUNTLET_PATH) as Texture2D
	if not raw_tex:
		return
	var img: Image = raw_tex.get_image()
	if not img or img.is_empty():
		Input.set_custom_mouse_cursor(raw_tex, Input.CURSOR_ARROW, Vector2(6, 4))
		return

	img = img.duplicate()
	img.convert(Image.FORMAT_RGBA8)
	img.resize(40, 40, Image.INTERPOLATE_LANCZOS)

	var cursor_tex: ImageTexture = ImageTexture.create_from_image(img)
	Input.set_custom_mouse_cursor(cursor_tex, Input.CURSOR_ARROW, Vector2(5, 3))
	Input.set_custom_mouse_cursor(cursor_tex, Input.CURSOR_POINTING_HAND, Vector2(5, 3))

func _load_game_data() -> void:
	if not FileAccess.file_exists(GAME_DATA_PATH):
		push_error("Main: Could not find " + GAME_DATA_PATH)
		return

	var file := FileAccess.open(GAME_DATA_PATH, FileAccess.READ)
	if not file:
		push_error("Main: Failed to open " + GAME_DATA_PATH)
		return

	var json_text: String = file.get_as_text()
	file.close()

	var json := JSON.new()
	if json.parse(json_text) == OK and json.data is Dictionary:
		game_data = json.data
	else:
		push_error("Main: JSON parse error in game_data.json: " + json.get_error_message())

func _load_mutants_data() -> void:
	if FileAccess.file_exists(MUTANTS_DATA_PATH):
		var file := FileAccess.open(MUTANTS_DATA_PATH, FileAccess.READ)
		if file:
			var text: String = file.get_as_text()
			file.close()
			var json := JSON.new()
			if json.parse(text) == OK:
				if json.data is Dictionary and json.data.has("mutants"):
					mutants_pool = json.data["mutants"]
					return
				elif json.data is Array:
					mutants_pool = json.data
					return

	if game_data.has("mutants") and game_data["mutants"] is Array:
		mutants_pool = game_data["mutants"]

func get_game_data() -> Dictionary:
	if game_data.is_empty():
		_load_game_data()
	return game_data

func get_mutants_pool() -> Array:
	if mutants_pool.is_empty():
		_load_mutants_data()
	return mutants_pool

func _run_with_loading_screen(loading_msg: String, switch_fn: Callable) -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	get_tree().paused = false

	var loader: LoadingScreen = loading_screen_scene.instantiate() as LoadingScreen
	add_child(loader)
	await loader.play_transition(loading_msg, switch_fn)
	_is_transitioning = false

func go_to_main_menu(use_loading_screen: bool = false) -> void:
	get_tree().paused = false
	if not use_loading_screen:
		if current_scene:
			current_scene.queue_free()
		current_scene = main_menu_scene.instantiate()
		add_child(current_scene)
		return

	_run_with_loading_screen("Returning to Citadel Gate...", func():
		if current_scene:
			current_scene.queue_free()
		current_scene = main_menu_scene.instantiate()
		add_child(current_scene)
	)

func go_to_base() -> void:
	# Check before saving or switching scenes so a missing binary cannot strand
	# the player or overwrite a partially restored island.
	if GameManager and GameManager.world_layout in ["floating_islands_v1", "floating_islands_v2"]:
		if not NativeStardustRequirement.probe().get("ok", false):
			var dialog := AcceptDialog.new()
			dialog.title = "Native stardust required"
			dialog.dialog_text = NativeStardustRequirement.MESSAGE
			add_child(dialog)
			dialog.confirmed.connect(dialog.queue_free)
			dialog.close_requested.connect(dialog.queue_free)
			dialog.popup_centered()
			return
	if SaveManager:
		SaveManager.save_game()

	_run_with_loading_screen("Entering Floating Sanctuary...", func():
		if current_scene:
			current_scene.queue_free()
		current_scene = base_scene.instantiate()
		add_child(current_scene)
	)

func go_to_combat(replay_context: Dictionary = {}) -> void:
	# Replays retain their exact snapshot; only a new normal encounter asks for
	# owned squad selection. Cancel keeps the current world/menu intact.
	if not replay_context.is_empty():
		_start_combat(replay_context)
		return
	if _is_transitioning or is_instance_valid(_squad_selector):
		return
	_squad_selector = (load("res://Scenes/UI/SquadSelectUI.tscn") as PackedScene).instantiate() as SquadSelectUI
	_squad_selector.confirmed.connect(func(squad: Array[Dictionary]) -> void:
		_squad_selector = null
		_start_combat({}, squad)
	)
	_squad_selector.cancelled.connect(func() -> void: _squad_selector = null)
	add_child(_squad_selector)

func _start_combat(replay_context: Dictionary = {}, player_squad: Array[Dictionary] = []) -> void:
	GameManager.sync_placed_buildings_snapshot()
	if SaveManager:
		SaveManager.save_game()

	_run_with_loading_screen("Entering Neon Colosseum...", func():
		if current_scene:
			current_scene.queue_free()
		current_scene = combat_scene.instantiate()
		if current_scene.has_method("configure_3v3_arena"):
			current_scene.configure_3v3_arena(get_mutants_pool(), get_game_data(), replay_context)
		if replay_context.is_empty() and not player_squad.is_empty():
			current_scene.configure_player_squad(player_squad)
		add_child(current_scene)
	)

# Arena I uses its own attempt and result transaction. The ordinary 3v3 arena
# remains available separately and never consumes campaign result signals.
func go_to_arena_i(notice: String = "") -> void:
	if _is_transitioning:
		return
	# Preserve the live sanctuary before replacing it with the campaign map.
	if current_scene and not current_scene.has_method("configure_campaign") and not current_scene.has_method("claim_victory"):
		GameManager.sync_placed_buildings_snapshot()
		if SaveManager and not SaveManager.save_game():
			var dialog := AcceptDialog.new()
			dialog.title = "Unable to save"
			dialog.dialog_text = "The sanctuary could not be saved. Campaign was not opened."
			add_child(dialog)
			dialog.confirmed.connect(dialog.queue_free)
			dialog.close_requested.connect(dialog.queue_free)
			dialog.popup_centered()
			return
	var progress: Dictionary = GameManager.get_arena_i_progress()
	var highest: int = int(progress.highest_cleared) if progress.get("ok", false) else -1
	var message := notice
	if highest < 0:
		message = "Campaign progress could not be read. Battles are disabled; your save data has not been reset."
	_run_with_loading_screen("Opening Ember Crucible...", func() -> void:
		if current_scene:
			current_scene.queue_free()
		var scene: Node = (load("res://Scenes/UI/ArenaIMapPreview.tscn") as PackedScene).instantiate()
		scene.call("configure_campaign", highest, message)
		scene.connect("close_requested", go_to_base)
		scene.connect("fight_requested", _choose_arena_i_squad)
		current_scene = scene
		add_child(current_scene)
	)

func _choose_arena_i_squad(level: int) -> void:
	if _is_transitioning or is_instance_valid(_squad_selector):
		return
	var progress: Dictionary = GameManager.get_arena_i_progress()
	if not progress.get("ok", false) or level < 1 or level > mini(100, int(progress.highest_cleared) + 1):
		return
	_squad_selector = (load("res://Scenes/UI/SquadSelectUI.tscn") as PackedScene).instantiate() as SquadSelectUI
	_squad_selector.campaign_mode = true
	_squad_selector.confirmed.connect(func(squad: Array[Dictionary]) -> void:
		_squad_selector = null
		_start_arena_i_attempt(level, squad)
	)
	_squad_selector.cancelled.connect(func() -> void: _squad_selector = null)
	add_child(_squad_selector)

func _start_arena_i_attempt(level: int, squad: Array[Dictionary]) -> void:
	var progress: Dictionary = GameManager.get_arena_i_progress()
	if not progress.get("ok", false):
		go_to_arena_i("Campaign progress is unavailable.")
		return
	var attempt: Node = load("res://Scripts/Campaign/ArenaIAttempt.gd").new()
	attempt.connect("attempt_finished", _arena_i_attempt_finished.bind(attempt))
	add_child(attempt)
	var started: Dictionary = attempt.call("begin", level, int(progress.highest_cleared), squad, GameManager.mutant_catalog)
	if not started.get("ok", false):
		attempt.queue_free()
		go_to_arena_i("Could not start battle: %s. Check that your selected mutants are not breeding." % str(started.get("reason", "unknown")))
		return
	if current_scene:
		current_scene.queue_free()
	current_scene = attempt

func _arena_i_attempt_finished(won: bool, level: int, _uids: Array, reason: String, attempt: Node) -> void:
	if attempt != current_scene or not is_instance_valid(attempt):
		return
	if not won:
		var message := "Your squad was defeated. No campaign rewards were awarded." if reason == "defeated" else "The battle could not be completed (%s). No rewards were awarded." % reason
		_show_arena_i_result(attempt, level, message, false)
		return
	var result: Dictionary = attempt.call("claim_victory")
	if result.get("ok", false):
		_show_arena_i_result(attempt, level, _arena_i_saved_reward_text(level, result), false, int(result.get("gold", 0)) > 0, bool(result.get("xp_awarded", false)), bool(result.get("boss_victory", false)))
	else:
		_show_arena_i_result(attempt, level, "Victory, but rewards could not be saved (%s). Retry before leaving." % str(result.get("reason", "unknown")), true)

func _arena_i_saved_reward_text(level: int, result: Dictionary) -> String:
	var replay := bool(result.get("already_cleared", false))
	var lines: Array[String] = ["Level %d %s" % [level, "replayed!" if replay else "cleared!"], "+%d gold" % int(result.get("gold", 0))]
	for reward in result.get("rewards", []):
		if not reward is Dictionary:
			continue
		var amount := int(reward.get("amount", 0))
		match str(reward.get("type", "")):
			"mutant_xp":
				lines.append("Up to +%d XP per squad member (level cap applies)" % amount)
			"item":
				var item: Dictionary = preload("res://Scripts/World/BreedDnaItems.gd").item_data(str(reward.get("item_id", "")))
				lines.append("+%d %s" % [amount, str(item.get("name", "DNA item"))])
			"larva":
				var mutant: Dictionary = GameManager.mutant_catalog.get(str(reward.get("mutant_id", "")), {})
				lines.append("+%d %s larva" % [amount, str(mutant.get("name", "mutant"))])
			"building":
				var building := "Gold Mine" if reward.get("building_id") == "GoldMine" else "Gold Vault"
				lines.append("+%d %s in building inventory" % [amount, building])
	lines.append("Rewards saved." if result.get("primary_written", true) else "Saved to backup; primary mirror failed.")
	return "\n".join(lines)

func _show_arena_i_result(attempt: Node, level: int, message: String, can_retry: bool, gold_awarded: bool = false, xp_awarded: bool = false, boss_victory: bool = false) -> void:
	var existing := get_node_or_null("ArenaIResult")
	if existing:
		existing.queue_free()
	var layer := CanvasLayer.new()
	layer.name = "ArenaIResult"
	layer.layer = 80
	add_child(layer)
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.015, 0.03, 0.92)
	layer.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if gold_awarded:
		preload("res://Scripts/UI/VFXOneShot.gd").screen_accent(shade, "reward", 0)
	# Separate owners avoid one result accent replacing another. Each is below
	# the real result panel and exists only after the transaction was saved.
	for accent in [[xp_awarded, "reward", 2], [boss_victory, "progression", 5]]:
		if accent[0]:
			var host := Control.new()
			host.mouse_filter = Control.MOUSE_FILTER_IGNORE
			shade.add_child(host)
			host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			preload("res://Scripts/UI/VFXOneShot.gd").screen_accent(host, str(accent[1]), int(accent[2]))
	var center := CenterContainer.new()
	layer.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360, 0)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	panel.add_child(column)
	var title := Label.new()
	title.text = "ARENA I · LEVEL %d" % level
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	column.add_child(title)
	var status := Label.new()
	status.text = message
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.x = 330
	column.add_child(status)
	if can_retry:
		var retry := Button.new()
		retry.text = "RETRY SAVE"
		retry.custom_minimum_size.y = 48
		column.add_child(retry)
		retry.pressed.connect(func() -> void:
			if not is_instance_valid(attempt) or attempt != current_scene:
				return
			var result: Dictionary = attempt.call("claim_victory")
			if result.get("ok", false):
				layer.queue_free()
				_show_arena_i_result(attempt, level, _arena_i_saved_reward_text(level, result), false, int(result.get("gold", 0)) > 0, bool(result.get("xp_awarded", false)), bool(result.get("boss_victory", false)))
			else:
				status.text = "Still unable to save (%s). You may retry or leave without rewards." % str(result.get("reason", "unknown"))
		)
	var back := Button.new()
	back.text = "LEAVE WITHOUT REWARDS" if can_retry else "RETURN TO ARENA I"
	back.custom_minimum_size.y = 48
	column.add_child(back)
	back.pressed.connect(func() -> void:
		layer.queue_free()
		go_to_arena_i()
	)
