extends Node

const GAME_DATA_PATH: String = "res://Data/game_data.json"
const MUTANTS_DATA_PATH: String = "res://Data/mutants.json"
const CURSOR_GAUNTLET_PATH: String = "res://Assets/UI/cursor_gauntlet.png"

var main_menu_scene: PackedScene = preload("res://Scenes/UI/MainMenu.tscn")
var base_scene: PackedScene = preload("res://Scenes/worldmap.tscn")
var combat_scene: PackedScene = preload("res://Scenes/combat_scene.tscn")
var loading_screen_scene: PackedScene = preload("res://Scenes/UI/LoadingScreen.tscn")

var current_scene: Node = null
var game_data: Dictionary = {}
var mutants_pool: Array = []
var _is_transitioning: bool = false

func _ready() -> void:
	_setup_custom_gauntlet_cursor()
	_load_game_data()
	_load_mutants_data()
	go_to_main_menu(false)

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
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c: Color = img.get_pixel(x, y)
			var max_ch: float = maxf(c.r, maxf(c.g, c.b))
			if max_ch < 0.08:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			elif max_ch < 0.16:
				var a: float = (max_ch - 0.08) / 0.08
				img.set_pixel(x, y, Color(c.r, c.g, c.b, c.a * a))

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
	GameManager.sync_placed_buildings_snapshot()
	if SaveManager:
		SaveManager.save_game()

	_run_with_loading_screen("Entering Neon Colosseum...", func():
		if current_scene:
			current_scene.queue_free()
		current_scene = combat_scene.instantiate()
		if current_scene.has_method("configure_3v3_arena"):
			current_scene.configure_3v3_arena(get_mutants_pool(), get_game_data(), replay_context)
		add_child(current_scene)
	)
