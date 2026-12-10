extends Node

const GAME_DATA_PATH: String = "res://Data/game_data.json"
const MUTANTS_DATA_PATH: String = "res://Data/mutants.json"
const CURSOR_GAUNTLET_PATH: String = "res://Assets/UI/cursor_gauntlet.png"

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

func _ready() -> void:
	_setup_custom_gauntlet_cursor()
	_load_game_data()
	_load_mutants_data()
	go_to_main_menu(false)
	_play_title_splash_once()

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
