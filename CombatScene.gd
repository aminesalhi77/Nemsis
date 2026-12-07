extends Node

const MUTANTS_DATA_PATH: String = "res://Data/mutants.json"
const GAME_DATA_PATH: String = "res://Data/game_data.json"
const WARRIOR_SHEET_PATH: String = "res://warrior_sheet.png"
const FOREGROUND_DIR_PATH: String = "res://Assets/Environment/Foreground"
const PAUSE_MENU_SCENE_PATH: String = "res://Scenes/UI/PauseMenu.tscn"
const VICTORY_SCREEN_SCENE_PATH: String = "res://Scenes/UI/VictoryScreen.tscn"
const DEFEAT_SCREEN_SCENE_PATH: String = "res://Scenes/UI/DefeatScreen.tscn"
const UIManagerScript = preload("res://UIManager.gd")

# Strict Z-Index / Canvas Layer Hierarchy:
# 1. Background (Bottom): BackgroundCanvas (layer = -10) -> AnimatedBackground
# 2. Fighters (Middle):   PlayerTeamSprites & EnemyTeamSprites (z_index = 0)
# 3. Foreground (Top):    ForegroundEnvironment (z_index = 10)
# 4. VFX Flash:           VFXCanvas (layer = 15) -> HitFlashOverlay
# 5. Combat UI (Topmost): CombatUI (layer = 20)

@export_group("Environment & Foreground")
@export var foreground_textures: Array[Texture2D] = []
@export var background_pulse_speed: float = 1.4
@export var background_pan_amount: Vector2 = Vector2(18.0, 8.0)
@export var background_zoom_pulse: float = 0.035

@export_group("Combat Camera & VFX")
@export var light_shake_intensity: float = 5.5
@export var light_shake_duration: float = 0.16
@export var legendary_shake_intensity: float = 15.0
@export var legendary_shake_duration: float = 0.34

var turn_manager: TurnManager
var visual_controller: CombatVisualController

var animated_background: TextureRect
var background_anim_player: AnimationPlayer
var foreground_environment: Node2D
var combat_camera: Camera2D
var hit_flash_overlay: ColorRect

var _bg_anim_time: float = 0.0
var _hp_pulse_time: float = 0.0
var _shake_time_left: float = 0.0
var _shake_duration_total: float = 0.0
var _shake_intensity_current: float = 0.0
var _flash_tween: Tween

var mutants_pool: Array = []
var game_data: Dictionary = {}

var player_animators: Array[CombatSpriteAnimator] = []
var enemy_animators: Array[CombatSpriteAnimator] = []

var hud_cards: Dictionary = {}

# Battle Replay & Deterministic Encounter State
var encounter_seed: int = 0
var is_replay_battle: bool = false
var _initial_player_dicts: Array[Dictionary] = []
var _initial_enemy_dicts: Array[Dictionary] = []

# Speed & Auto-Battle Controls
var is_double_speed: bool = false
var is_auto_battle: bool = false

# UI Nodes
var league_banner_label: Label
var round_banner_label: Label
var log_label: Label
var attack_button: Button
var special_button: Button
var speed_button: Button
var auto_button: Button
var retreat_button: Button

# End-of-Battle Modal Overlay
var end_modal: PanelContainer
var end_title_label: Label
var end_summary_label: Label
var replay_button: Button
var return_base_button: Button

var _is_animating_turn: bool = false

func configure_3v3_arena(
	shared_mutants: Array,
	shared_game_data: Dictionary = {},
	replay_context: Dictionary = {}
) -> void:
	if not shared_mutants.is_empty():
		mutants_pool = shared_mutants
	if not shared_game_data.is_empty():
		game_data = shared_game_data

	if not replay_context.is_empty():
		is_replay_battle = true
		encounter_seed = int(replay_context.get("seed", 12345))
		_initial_player_dicts.clear()
		_initial_enemy_dicts.clear()
		for pd in replay_context.get("player_dicts", []):
			if pd is Dictionary:
				_initial_player_dicts.append((pd as Dictionary).duplicate(true))
		for ed in replay_context.get("enemy_dicts", []):
			if ed is Dictionary:
				_initial_enemy_dicts.append((ed as Dictionary).duplicate(true))

func _ready() -> void:
	_ensure_data_loaded()

	var rng := RandomNumberGenerator.new()
	if not is_replay_battle or encounter_seed == 0:
		rng.randomize()
		encounter_seed = int(rng.seed)
	else:
		rng.seed = encounter_seed
	seed(encounter_seed)

	# 1. Initialize Layered Scene Architecture (Background -> Camera -> Fighters -> Foreground -> VFX -> UI)
	_setup_animated_background()
	_setup_camera_and_vfx()

	# 2. Draft or Restore Deterministic 3v3 Rosters
	if _initial_player_dicts.size() < 3 or _initial_enemy_dicts.size() < 3:
		_initial_player_dicts = _pick_player_squad_mutants(3, rng)
		_initial_enemy_dicts = _pick_league_scaled_enemies(3, rng)

	var p_team: Array[CharacterStats] = []
	var e_team: Array[CharacterStats] = []

	for i in range(3):
		var p_stat: CharacterStats = _build_stats_from_mutant_dict(_initial_player_dicts[i])
		p_stat.formation_slot = _slot_from_index(i)
		p_team.append(p_stat)

		var e_stat: CharacterStats = _build_stats_from_mutant_dict(_initial_enemy_dicts[i])
		e_stat.formation_slot = _slot_from_index(i)
		e_team.append(e_stat)

	# 3. Arrange Staggered 3v3 Fighters (Middle Layer: z_index = 0)
	_setup_team_sprites(p_team, e_team)

	# 4. Spawn Randomized Foreground Props (Top World Layer: z_index = 10, below UI)
	_spawn_foreground_objects(rng)

	# 5. Configure TurnManager
	turn_manager = get_node_or_null("TurnManager") as TurnManager
	if not turn_manager:
		turn_manager = TurnManager.new()
		turn_manager.name = "TurnManager"
		add_child(turn_manager)

	turn_manager.player_team = p_team
	turn_manager.enemy_team = e_team

	# 6. Bind CombatVisualController
	visual_controller = get_node_or_null("VisualController") as CombatVisualController
	if not visual_controller:
		visual_controller = CombatVisualController.new()
		visual_controller.name = "VisualController"
		add_child(visual_controller)

	visual_controller.bind_teams(turn_manager, player_animators, enemy_animators)

	# 7. Build Combat UI (Topmost Layer: layer = 20)
	_setup_combat_ui(p_team, e_team)

	# 8. Connect TurnManager signals & start battle
	turn_manager.round_started.connect(_on_round_started)
	turn_manager.turn_ready.connect(_on_turn_ready)
	turn_manager.mana_changed.connect(func(_c: CharacterStats, _m: int): _refresh_all_fighter_cards())
	turn_manager.attack_performed.connect(_on_attack_performed)
	turn_manager.combatant_defeated.connect(_on_combatant_defeated)
	turn_manager.combat_ended.connect(_on_combat_ended)

	var league_info: Dictionary = GameManager.get_current_league()
	var mode_tag: String = "[BATTLE REPLAY — Seed #%d]" % (encounter_seed % 100000) if is_replay_battle else "[%s]" % str(league_info.get("name", "Bronze League")).to_upper()
	_append_log("=== COLOSSEUM 3v3 %s ===" % mode_tag)

	turn_manager.start_combat()
	_refresh_all_fighter_cards()

func _process(delta: float) -> void:
	_update_animated_background(delta)
	_update_camera_shake(delta)
	_update_active_hp_bar_pulse(delta)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if get_node_or_null("PauseMenu"):
			return
		var scene: PackedScene = load(PAUSE_MENU_SCENE_PATH) as PackedScene
		if scene:
			var pause_menu: CanvasLayer = scene.instantiate() as CanvasLayer
			pause_menu.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
			add_child(pause_menu)
			get_tree().paused = true
			get_viewport().set_input_as_handled()

func _update_active_hp_bar_pulse(delta: float) -> void:
	if not turn_manager or not turn_manager.combat_active:
		return
	_hp_pulse_time += delta * 6.5
	var active_actor: CharacterStats = turn_manager.get_current_actor()
	var pulse_val: float = 0.5 + 0.5 * sin(_hp_pulse_time)

	for fighter in hud_cards.keys():
		var c: CharacterStats = fighter as CharacterStats
		var ui: Dictionary = hud_cards[fighter]
		var hp_bar: ProgressBar = ui["hp_bar"] as ProgressBar
		var hp_fill: StyleBoxFlat = ui.get("hp_fill") as StyleBoxFlat
		var is_player: bool = bool(ui["is_player"])
		var base_col: Color = Color("2ecc71") if is_player else Color("e74c3c")

		if c == active_actor and c.is_alive():
			hp_bar.pivot_offset = hp_bar.size * 0.5
			var s_pulse: float = 1.0 + 0.04 * pulse_val
			hp_bar.scale = Vector2(s_pulse, s_pulse)
			if hp_fill:
				hp_fill.bg_color = base_col.lerp(Color("fff29c"), 0.48 * pulse_val)
		else:
			hp_bar.scale = Vector2.ONE
			if hp_fill:
				hp_fill.bg_color = base_col

# --- TASK 1: FULL-SCREEN ANIMATED BACKGROUND (Bottom Layer) ---

func _setup_animated_background() -> void:
	var bg_canvas: CanvasLayer = get_node_or_null("BackgroundCanvas") as CanvasLayer
	if not bg_canvas:
		bg_canvas = CanvasLayer.new()
		bg_canvas.name = "BackgroundCanvas"
		add_child(bg_canvas)
	bg_canvas.layer = -10 # Strictly at the bottom beneath all world sprites & UI

	animated_background = bg_canvas.get_node_or_null("AnimatedBackground") as TextureRect
	if not animated_background:
		animated_background = TextureRect.new()
		animated_background.name = "AnimatedBackground"
		bg_canvas.add_child(animated_background)

	# Enforce PRESET_FULL_RECT + STRETCH_KEEP_ASPECT_COVERED across any monitor resolution
	animated_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	animated_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	animated_background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	animated_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Texture slot intentionally left unassigned if empty in Inspector so user can drop in their arena image

	background_anim_player = bg_canvas.get_node_or_null("BackgroundAnimationPlayer") as AnimationPlayer
	if not background_anim_player:
		background_anim_player = AnimationPlayer.new()
		background_anim_player.name = "BackgroundAnimationPlayer"
		bg_canvas.add_child(background_anim_player)

	_build_stadium_pulse_animation()

func _build_stadium_pulse_animation() -> void:
	if not background_anim_player or not animated_background:
		return

	# Configure subtle ambient stadium crowd/lighting pulse via AnimationPlayer + smooth pan in _process
	var anim := Animation.new()
	anim.length = 6.0
	anim.loop_mode = Animation.LOOP_LINEAR

	var mod_track: int = anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(mod_track, NodePath("AnimatedBackground:self_modulate"))
	anim.track_insert_key(mod_track, 0.0, Color(0.94, 0.96, 1.0, 1.0))
	anim.track_insert_key(mod_track, 3.0, Color(1.08, 1.04, 1.10, 1.0))
	anim.track_insert_key(mod_track, 6.0, Color(0.94, 0.96, 1.0, 1.0))

	var lib := AnimationLibrary.new()
	lib.add_animation("stadium_pulse", anim)
	if background_anim_player.has_animation_library(""):
		background_anim_player.remove_animation_library("")
	background_anim_player.add_animation_library("", lib)
	background_anim_player.play("stadium_pulse")

func _update_animated_background(delta: float) -> void:
	if not animated_background:
		return

	_bg_anim_time += delta * background_pulse_speed
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	animated_background.pivot_offset = vp_size * 0.5

	# Overscan scale slightly so panning never reveals screen edges on any monitor aspect ratio
	var base_overscan: float = 1.06
	var pulse_zoom: float = base_overscan + sin(_bg_anim_time * 0.85) * background_zoom_pulse
	animated_background.scale = Vector2(pulse_zoom, pulse_zoom)
	animated_background.position = Vector2(
		sin(_bg_anim_time * 0.55) * background_pan_amount.x,
		cos(_bg_anim_time * 0.40) * background_pan_amount.y
	)

# --- TASK 2: RANDOMIZED FOREGROUND ENVIRONMENT (Top World Layer: z_index = 10) ---

func _spawn_foreground_objects(rng: RandomNumberGenerator) -> void:
	foreground_environment = get_node_or_null("ForegroundEnvironment") as Node2D
	if not foreground_environment:
		foreground_environment = Node2D.new()
		foreground_environment.name = "ForegroundEnvironment"
		add_child(foreground_environment)

	# Strictly above Fighters (z_index = 0), strictly below VFXCanvas (layer 15) & CombatUI (layer 20)
	foreground_environment.z_index = 10
	foreground_environment.z_as_relative = false

	for child in foreground_environment.get_children():
		child.queue_free()

	# Auto-discover textures dropped into res://Assets/Environment/Foreground/ if foreground_textures is empty
	var available_textures: Array[Texture2D] = []
	for tex in foreground_textures:
		if tex != null:
			available_textures.append(tex)

	if available_textures.is_empty():
		available_textures = _load_textures_from_foreground_folder()

	var spawn_count: int = rng.randi_range(2, 4)
	for i in range(spawn_count):
		var prop := Sprite2D.new()
		prop.name = "ForegroundProp_%d" % (i + 1)

		if not available_textures.is_empty():
			var tex_idx: int = rng.randi_range(0, available_textures.size() - 1)
			prop.texture = available_textures[tex_idx]

		# Alternate / randomize left flank (X: 50..300) and right flank (X: 900..1100) near bottom
		# Never spawns in center X (301..899) where the 6 fighters stand!
		var place_on_left: bool = (i % 2 == 0) if i < 2 else (rng.randf() < 0.5)
		var pos_x: float = rng.randf_range(50.0, 300.0) if place_on_left else rng.randf_range(900.0, 1100.0)
		var pos_y: float = rng.randf_range(520.0, 635.0)

		prop.position = Vector2(pos_x, pos_y)
		prop.flip_h = not place_on_left
		var rand_scale: float = rng.randf_range(0.85, 1.15)
		prop.scale = Vector2(rand_scale, rand_scale)
		# Darken foreground silhouettes slightly for atmospheric depth
		prop.modulate = Color(0.82, 0.86, 0.95, 0.94)

		foreground_environment.add_child(prop)

func _load_textures_from_foreground_folder() -> Array[Texture2D]:
	var discovered: Array[Texture2D] = []
	var dir := DirAccess.open(FOREGROUND_DIR_PATH)
	if not dir:
		return discovered

	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir():
			var clean_name: String = file_name.trim_suffix(".import")
			if clean_name.ends_with(".png") or clean_name.ends_with(".jpg") or clean_name.ends_with(".webp"):
				var full_path: String = "%s/%s" % [FOREGROUND_DIR_PATH, clean_name]
				if ResourceLoader.exists(full_path):
					var tex: Texture2D = load(full_path) as Texture2D
					if tex and not discovered.has(tex):
						discovered.append(tex)
		file_name = dir.get_next()
	dir.list_dir_end()
	return discovered

# --- TASK 3: COMBAT VFX JUICE (Camera2D Screen Shake + 0.1s Damage Flash Overlay) ---

func _setup_camera_and_vfx() -> void:
	combat_camera = get_node_or_null("CombatCamera") as Camera2D
	if not combat_camera:
		combat_camera = Camera2D.new()
		combat_camera.name = "CombatCamera"
		add_child(combat_camera)

	combat_camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	combat_camera.position = Vector2.ZERO
	combat_camera.offset = Vector2.ZERO
	combat_camera.enabled = true
	combat_camera.make_current()

	var vfx_canvas: CanvasLayer = get_node_or_null("VFXCanvas") as CanvasLayer
	if not vfx_canvas:
		vfx_canvas = CanvasLayer.new()
		vfx_canvas.name = "VFXCanvas"
		add_child(vfx_canvas)
	vfx_canvas.layer = 15 # Above ForegroundEnvironment (z_index 10), below CombatUI (layer 20)

	hit_flash_overlay = vfx_canvas.get_node_or_null("HitFlashOverlay") as ColorRect
	if not hit_flash_overlay:
		hit_flash_overlay = ColorRect.new()
		hit_flash_overlay.name = "HitFlashOverlay"
		vfx_canvas.add_child(hit_flash_overlay)

	hit_flash_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hit_flash_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hit_flash_overlay.color = Color(1.0, 1.0, 1.0, 0.0)

func screen_shake(intensity: float, duration: float) -> void:
	if duration <= 0.0 or intensity <= 0.0:
		return
	_shake_intensity_current = maxf(_shake_intensity_current, intensity)
	_shake_duration_total = maxf(0.01, duration)
	_shake_time_left = maxf(_shake_time_left, duration)

func _update_camera_shake(delta: float) -> void:
	if not combat_camera:
		return

	if _shake_time_left > 0.0:
		_shake_time_left = maxf(0.0, _shake_time_left - delta)
		var decay: float = _shake_time_left / _shake_duration_total
		var cur_mag: float = _shake_intensity_current * decay
		combat_camera.offset = Vector2(
			randf_range(-cur_mag, cur_mag),
			randf_range(-cur_mag, cur_mag)
		)
		if _shake_time_left <= 0.0:
			_shake_intensity_current = 0.0
			combat_camera.offset = Vector2.ZERO
	elif combat_camera.offset != Vector2.ZERO:
		combat_camera.offset = Vector2.ZERO

func _trigger_damage_flash(is_heavy: bool = false) -> void:
	if not hit_flash_overlay:
		return
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()

	var peak_alpha: float = 0.52 if is_heavy else 0.30
	hit_flash_overlay.color = Color(1.0, 1.0, 1.0, peak_alpha)
	_flash_tween = create_tween()
	_flash_tween.tween_property(hit_flash_overlay, "color:a", 0.0, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

# --- DATA LOADING, MUTANT SPRITE SHEET RESOLUTION & LEAGUE SCALING ---

func _slot_from_index(idx: int) -> CharacterStats.FormationSlot:
	if idx == 0:
		return CharacterStats.FormationSlot.VANGUARD
	elif idx == 1:
		return CharacterStats.FormationSlot.CENTER
	return CharacterStats.FormationSlot.FLANK

func _ensure_data_loaded() -> void:
	if game_data.is_empty():
		var main_node: Node = get_node_or_null("/root/Main")
		if main_node and main_node.has_method("get_game_data"):
			game_data = main_node.get_game_data()
		elif not GameManager.game_data.is_empty():
			game_data = GameManager.game_data
		elif FileAccess.file_exists(GAME_DATA_PATH):
			var g_file := FileAccess.open(GAME_DATA_PATH, FileAccess.READ)
			if g_file:
				var g_json := JSON.new()
				if g_json.parse(g_file.get_as_text()) == OK and g_json.data is Dictionary:
					game_data = g_json.data
				g_file.close()

	if mutants_pool.is_empty():
		var main_node: Node = get_node_or_null("/root/Main")
		if main_node and main_node.has_method("get_mutants_pool"):
			mutants_pool = main_node.get_mutants_pool()

	if mutants_pool.is_empty() and FileAccess.file_exists(MUTANTS_DATA_PATH):
		var m_file := FileAccess.open(MUTANTS_DATA_PATH, FileAccess.READ)
		if m_file:
			var m_json := JSON.new()
			if m_json.parse(m_file.get_as_text()) == OK:
				if m_json.data is Dictionary and m_json.data.has("mutants"):
					mutants_pool = m_json.data["mutants"]
				elif m_json.data is Array:
					mutants_pool = m_json.data
			m_file.close()

	if mutants_pool.is_empty() and game_data.has("mutants") and game_data["mutants"] is Array:
		mutants_pool = game_data["mutants"]

func _pick_player_squad_mutants(count: int, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var owned_dicts: Array[Dictionary] = GameManager.get_all_owned_mutant_dicts()
	if owned_dicts.size() < count:
		return _pick_league_scaled_enemies(count, rng)

	owned_dicts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.get("tier", 1)) != int(b.get("tier", 1)):
			return int(a.get("tier", 1)) > int(b.get("tier", 1))
		return int(a.get("level", 1)) > int(b.get("level", 1))
	)

	var picked: Array[Dictionary] = []
	for i in range(count):
		picked.append(owned_dicts[i].duplicate(true))
	return picked

func _pick_league_scaled_enemies(count: int, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var league: Dictionary = GameManager.get_current_league()
	var lvl_range: Array = league.get("enemy_level_range", [1, 3])
	var min_lv: int = int(lvl_range[0]) if lvl_range.size() > 0 else 1
	var max_lv: int = int(lvl_range[1]) if lvl_range.size() > 1 else 3

	var result: Array[Dictionary] = []
	var pool_size: int = mutants_pool.size()

	for i in range(count):
		var base_dict: Dictionary = {}
		if pool_size > 0:
			var pick_idx: int = rng.randi_range(0, pool_size - 1)
			base_dict = (mutants_pool[pick_idx] as Dictionary).duplicate(true)
		else:
			base_dict = {
				"id": "fallback_%d" % i,
				"name": "Cyber Gladiator #%d" % (i + 1),
				"family": "Mechatron",
				"tier": 1,
				"rarity": "Rare",
				"hp": 240,
				"attack": 38,
				"defense": 14,
				"speed": 40 + i * 8,
				"element": "Mecha",
				"trait": "Stoic"
			}

		var e_lvl: int = rng.randi_range(min_lv, max_lv)
		var extra_lvls: int = maxi(0, e_lvl - 1)
		base_dict["level"] = e_lvl
		base_dict["hp"] = int(base_dict.get("hp", 220)) + (12 * extra_lvls)
		base_dict["attack"] = int(base_dict.get("attack", 34)) + (3 * extra_lvls)
		base_dict["defense"] = int(base_dict.get("defense", 12)) + (1 * extra_lvls)
		base_dict["speed"] = int(base_dict.get("speed", 45)) + (1 * extra_lvls)
		result.append(base_dict)

	return result

func _build_stats_from_mutant_dict(data: Dictionary) -> CharacterStats:
	var m_id: String = str(data.get("id", "mutant_000"))
	var m_name: String = str(data.get("name", "Unknown Mutant"))
	var m_family: String = str(data.get("family", "Pyroclast"))
	var m_tier: int = int(data.get("tier", 1))
	var m_level: int = int(data.get("level", 1))
	var m_rarity: String = str(data.get("rarity", "Common"))
	var hp: int = int(data.get("hp", 200))
	var atk: int = int(data.get("attack", 30))
	var def_val: int = int(data.get("defense", 10))
	var spd: int = int(data.get("speed", 50))
	var m_trait: String = str(data.get("trait", "Stoic"))
	var elem_enum: CharacterStats.Element = _parse_element(str(data.get("element", "Neutral")))

	return CharacterStats.new(
		m_name, hp, atk, def_val, spd, elem_enum, m_id, m_family, m_trait, m_tier, m_level, m_rarity
	)

func _parse_element(elem_name: String) -> CharacterStats.Element:
	match elem_name.to_lower():
		"pyro", "fire", "pyroclast":
			return CharacterStats.Element.FIRE
		"aqua", "water", "tideborn":
			return CharacterStats.Element.WATER
		"terra", "earth", "sylvan":
			return CharacterStats.Element.EARTH
		"aether", "air", "light", "aetherian":
			return CharacterStats.Element.AETHER
		"umbra", "shadow", "void", "umbral":
			return CharacterStats.Element.UMBRA
		"mecha", "tech", "steel", "mechatron":
			return CharacterStats.Element.MECHA
		"prism", "crystal", "prismatic":
			return CharacterStats.Element.PRISM
		_:
			return CharacterStats.Element.NEUTRAL

func _element_to_short_tag(elem: CharacterStats.Element) -> String:
	match elem:
		CharacterStats.Element.FIRE: return "Pyro"
		CharacterStats.Element.WATER: return "Aqua"
		CharacterStats.Element.EARTH: return "Terra"
		CharacterStats.Element.AETHER: return "Aether"
		CharacterStats.Element.UMBRA: return "Umbra"
		CharacterStats.Element.MECHA: return "Mecha"
		CharacterStats.Element.PRISM: return "Prism"
		_: return "Neutral"

func _get_element_color(elem: CharacterStats.Element) -> Color:
	match elem:
		CharacterStats.Element.FIRE: return Color("ff5522")
		CharacterStats.Element.WATER: return Color("1e90ff")
		CharacterStats.Element.EARTH: return Color("55b848")
		CharacterStats.Element.AETHER: return Color("ffd86b")
		CharacterStats.Element.UMBRA: return Color("9b4dff")
		CharacterStats.Element.MECHA: return Color("5cc8d7")
		CharacterStats.Element.PRISM: return Color("ff66c4")
		_: return Color.WHITE

func _resolve_mutant_sprite_sheet(fighter: CharacterStats, fallback_sheet: Texture2D) -> Texture2D:
	var file_stem: String = fighter.character_name.replace(" ", "_").replace("-", "_")
	var candidate_folders: Array[String] = [fighter.rarity, "Legendary", "Epic", "Rare", "Common"]
	for folder in candidate_folders:
		var path: String = "res://Assets/Mutants/%s/%s.png" % [folder, file_stem]
		if ResourceLoader.exists(path):
			var tex: Texture2D = load(path) as Texture2D
			if tex:
				return tex
	return fallback_sheet

# --- FIGHTERS FORMATION SETUP (Middle Layer: z_index = 0) ---

func _setup_team_sprites(p_team: Array[CharacterStats], e_team: Array[CharacterStats]) -> void:
	player_animators.clear()
	enemy_animators.clear()

	var fallback_sheet: Texture2D = load(WARRIOR_SHEET_PATH) as Texture2D

	var p_container: Node2D = get_node_or_null("PlayerTeamSprites") as Node2D
	if not p_container:
		p_container = Node2D.new()
		p_container.name = "PlayerTeamSprites"
		add_child(p_container)
	p_container.z_index = 0
	p_container.z_as_relative = false

	var e_container: Node2D = get_node_or_null("EnemyTeamSprites") as Node2D
	if not e_container:
		e_container = Node2D.new()
		e_container.name = "EnemyTeamSprites"
		add_child(e_container)
	e_container.z_index = 0
	e_container.z_as_relative = false

	var player_positions: Array[Vector2] = [
		Vector2(455, 295), # Vanguard
		Vector2(365, 375), # Center
		Vector2(280, 455)  # Flank
	]
	var enemy_positions: Array[Vector2] = [
		Vector2(695, 295), # Vanguard
		Vector2(785, 375), # Center
		Vector2(870, 455)  # Flank
	]
	var slot_titles: Array[String] = ["VANGUARD", "CENTER", "FLANK"]

	for i in range(3):
		var p_node_name: String = "PlayerSprite%d" % (i + 1)
		var p_anim: CombatSpriteAnimator = p_container.get_node_or_null(p_node_name) as CombatSpriteAnimator
		if not p_anim:
			p_anim = CombatSpriteAnimator.new()
			p_anim.name = p_node_name
			p_container.add_child(p_anim)
		var p_sheet: Texture2D = _resolve_mutant_sprite_sheet(p_team[i], fallback_sheet)
		_configure_animator_sheet(p_anim, p_sheet, p_sheet != fallback_sheet, p_team[i].element)
		p_anim.flip_h = false
		var p_scale: float = _compute_fighter_scale(p_sheet, p_team[i].tier)
		p_anim.scale = Vector2(p_scale, p_scale)
		p_anim.position = player_positions[i]
		_attach_formation_pedestal_label(p_anim, "%s | Lv.%d" % [slot_titles[i], p_team[i].mutant_level], Color("7fd4ff"))
		player_animators.append(p_anim)

		var e_node_name: String = "EnemySprite%d" % (i + 1)
		var e_anim: CombatSpriteAnimator = e_container.get_node_or_null(e_node_name) as CombatSpriteAnimator
		if not e_anim:
			e_anim = CombatSpriteAnimator.new()
			e_anim.name = e_node_name
			e_container.add_child(e_anim)
		var e_sheet: Texture2D = _resolve_mutant_sprite_sheet(e_team[i], fallback_sheet)
		_configure_animator_sheet(e_anim, e_sheet, e_sheet != fallback_sheet, e_team[i].element)
		e_anim.flip_h = true
		var e_scale: float = _compute_fighter_scale(e_sheet, e_team[i].tier)
		e_anim.scale = Vector2(e_scale, e_scale)
		e_anim.position = enemy_positions[i]
		_attach_formation_pedestal_label(e_anim, "%s | Lv.%d" % [slot_titles[i], e_team[i].mutant_level], Color("ff9eb5"))
		enemy_animators.append(e_anim)

func _configure_animator_sheet(
	anim: CombatSpriteAnimator,
	sheet: Texture2D,
	is_custom_mutant_sheet: bool,
	elem: CharacterStats.Element
) -> void:
	anim.texture_sheet = sheet
	anim.texture = sheet
	anim.hframes = 8
	anim.vframes = 4
	if is_custom_mutant_sheet:
		# Generated 8x4 mutant sheets use: Row 0=Idle, Row 1=Attack, Row 2=Hurt, Row 3=Death
		anim.idle_row = 0
		anim.attack_row = 1
		anim.hurt_row = 2
		anim.defeat_row = 3
		anim.frame_counts_per_row = [8, 8, 8, 8]
		anim.modulate = Color.WHITE
	else:
		anim.idle_row = 0
		anim.attack_row = 2
		anim.hurt_row = 3
		anim.defeat_row = 3
		anim.frame_counts_per_row = [6, 8, 8, 8]
		var elem_col: Color = _get_element_color(elem)
		anim.modulate = Color.WHITE.lerp(elem_col, 0.32)
	anim.self_modulate = Color.WHITE
	anim.play_animation("idle")

func _compute_fighter_scale(sheet: Texture2D, tier: int) -> float:
	if sheet:
		var frame_h: float = float(sheet.get_height()) / 4.0
		if frame_h > 0.0:
			var target_h: float = 135.0 if tier >= 2 else 118.0
			return clampf(target_h / frame_h, 0.32, 0.95)
	return 0.45 if tier >= 2 else 0.40

func _attach_formation_pedestal_label(sprite_node: Node2D, slot_text: String, col: Color) -> void:
	var existing: Label = sprite_node.get_node_or_null("FormationTag") as Label
	if not existing:
		existing = Label.new()
		existing.name = "FormationTag"
		existing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		existing.position = Vector2(-150, 95)
		existing.custom_minimum_size = Vector2(300, 26)
		existing.add_theme_font_size_override("font_size", 20)
		existing.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
		existing.add_theme_constant_override("shadow_offset_x", 1)
		existing.add_theme_constant_override("shadow_offset_y", 2)
		sprite_node.add_child(existing)
	existing.text = slot_text
	existing.add_theme_color_override("font_color", col)

# --- TOPMOST COMBAT UI (CanvasLayer layer = 20) ---

func _setup_combat_ui(p_team: Array[CharacterStats], e_team: Array[CharacterStats]) -> void:
	hud_cards.clear()
	var ui_theme: Theme = UIManagerScript.create_mobile_theme()

	var ui_layer := CanvasLayer.new()
	ui_layer.name = "CombatUI"
	ui_layer.layer = 20 # Strictly Topmost above ForegroundEnvironment (z=10) and VFXCanvas (layer=15)
	add_child(ui_layer)

	# Top Colosseum League & Turn Banner
	var banner_panel := PanelContainer.new()
	banner_panel.theme = ui_theme
	banner_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	banner_panel.offset_left = 265.0
	banner_panel.offset_right = -265.0
	banner_panel.offset_top = 8.0
	banner_panel.offset_bottom = 68.0
	ui_layer.add_child(banner_panel)

	var banner_vbox := VBoxContainer.new()
	banner_vbox.add_theme_constant_override("separation", 2)
	banner_panel.add_child(banner_vbox)

	var league: Dictionary = GameManager.get_current_league()
	league_banner_label = Label.new()
	league_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	league_banner_label.add_theme_color_override("font_color", Color("63f2ff"))
	league_banner_label.add_theme_font_size_override("font_size", 13)
	league_banner_label.text = "%s (%d Wins) — Loot: +%dG +%d Gems" % [
		str(league.get("name", "Bronze League")).to_upper(),
		GameManager.arena_wins,
		int(league.get("gold_reward", 500)),
		int(league.get("gem_reward", 2))
	]
	banner_vbox.add_child(league_banner_label)

	round_banner_label = Label.new()
	round_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	round_banner_label.add_theme_color_override("font_color", Color("ffd86b"))
	round_banner_label.add_theme_font_size_override("font_size", 14)
	banner_vbox.add_child(round_banner_label)

	# Left Column: Player 3 Fighter Cards
	var left_col := VBoxContainer.new()
	left_col.name = "PlayerTeamHUD"
	left_col.theme = ui_theme
	left_col.offset_left = 12.0
	left_col.offset_right = 260.0
	left_col.offset_top = 68.0
	left_col.offset_bottom = 468.0
	left_col.add_theme_constant_override("separation", 6)
	ui_layer.add_child(left_col)

	for fighter in p_team:
		left_col.add_child(_create_fighter_hud_card(fighter, true))

	# Right Column: Enemy 3 Fighter Cards
	var right_col := VBoxContainer.new()
	right_col.name = "EnemyTeamHUD"
	right_col.theme = ui_theme
	right_col.anchor_left = 1.0
	right_col.anchor_right = 1.0
	right_col.offset_left = -260.0
	right_col.offset_right = -12.0
	right_col.offset_top = 68.0
	right_col.offset_bottom = 468.0
	right_col.add_theme_constant_override("separation", 6)
	ui_layer.add_child(right_col)

	for fighter in e_team:
		right_col.add_child(_create_fighter_hud_card(fighter, false))

	# Bottom Command Deck
	var bottom_panel := PanelContainer.new()
	bottom_panel.theme = ui_theme
	bottom_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_panel.offset_left = 14.0
	bottom_panel.offset_right = -14.0
	bottom_panel.offset_top = -170.0
	bottom_panel.offset_bottom = -10.0
	ui_layer.add_child(bottom_panel)

	var bottom_hbox := HBoxContainer.new()
	bottom_hbox.add_theme_constant_override("separation", 14)
	bottom_panel.add_child(bottom_hbox)

	var scroll := ScrollContainer.new()
	scroll.name = "LogScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bottom_hbox.add_child(scroll)

	log_label = Label.new()
	log_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_label.add_theme_font_size_override("font_size", 13)
	scroll.add_child(log_label)

	var controls_col := VBoxContainer.new()
	controls_col.alignment = BoxContainer.ALIGNMENT_CENTER
	controls_col.add_theme_constant_override("separation", 6)
	controls_col.custom_minimum_size = Vector2(360, 0)
	bottom_hbox.add_child(controls_col)

	var strike_row := HBoxContainer.new()
	strike_row.add_theme_constant_override("separation", 8)
	controls_col.add_child(strike_row)

	attack_button = Button.new()
	attack_button.text = "Strike (+25 Mana)"
	attack_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	attack_button.custom_minimum_size = Vector2(170, 44)
	attack_button.pressed.connect(_on_attack_button_pressed)
	strike_row.add_child(attack_button)

	special_button = Button.new()
	special_button.text = "Special (2.5x)"
	special_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	special_button.custom_minimum_size = Vector2(170, 44)
	special_button.disabled = true
	special_button.pressed.connect(_on_special_button_pressed)
	_style_special_button(special_button)
	strike_row.add_child(special_button)

	var util_row := HBoxContainer.new()
	util_row.add_theme_constant_override("separation", 8)
	controls_col.add_child(util_row)

	speed_button = Button.new()
	speed_button.text = "Speed: 1x"
	speed_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speed_button.pressed.connect(_on_speed_toggle_pressed)
	util_row.add_child(speed_button)

	auto_button = Button.new()
	auto_button.text = "Auto: OFF"
	auto_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	auto_button.pressed.connect(_on_auto_toggle_pressed)
	util_row.add_child(auto_button)

	retreat_button = Button.new()
	retreat_button.text = "Retreat"
	retreat_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	retreat_button.pressed.connect(_on_retreat_pressed)
	util_row.add_child(retreat_button)

	_build_end_modal(ui_layer, ui_theme)

func _style_special_button(btn: Button) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("521b7a")
	sb.border_color = Color("63f2ff")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	var sb_hover := sb.duplicate() as StyleBoxFlat
	sb_hover.bg_color = Color("7026a6")
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb_hover)
	btn.add_theme_stylebox_override("focus", sb_hover)

func _build_end_modal(ui_layer: CanvasLayer, ui_theme: Theme) -> void:
	end_modal = PanelContainer.new()
	end_modal.theme = ui_theme
	end_modal.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	end_modal.offset_left = -230.0
	end_modal.offset_right = 230.0
	end_modal.offset_top = -135.0
	end_modal.offset_bottom = 135.0
	end_modal.visible = false
	ui_layer.add_child(end_modal)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	end_modal.add_child(vbox)

	end_title_label = Label.new()
	end_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_title_label.add_theme_font_size_override("font_size", 26)
	vbox.add_child(end_title_label)

	end_summary_label = Label.new()
	end_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	end_summary_label.add_theme_font_size_override("font_size", 15)
	vbox.add_child(end_summary_label)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	vbox.add_child(btn_row)

	replay_button = Button.new()
	replay_button.text = "Battle Replay (Same Seed)"
	replay_button.custom_minimum_size = Vector2(195, 44)
	replay_button.pressed.connect(_on_replay_pressed)
	btn_row.add_child(replay_button)

	return_base_button = Button.new()
	return_base_button.text = "Return to Sanctuary"
	return_base_button.custom_minimum_size = Vector2(195, 44)
	return_base_button.pressed.connect(_on_retreat_pressed)
	btn_row.add_child(return_base_button)

func _create_fighter_hud_card(fighter: CharacterStats, is_player: bool) -> PanelContainer:
	var card := PanelContainer.new()
	var card_sb := StyleBoxFlat.new()
	card_sb.bg_color = Color("0a1830") if is_player else Color("210f28")
	card_sb.bg_color.a = 0.94
	card_sb.border_color = Color("3d6ea8") if is_player else Color("8f3b5b")
	card_sb.set_border_width_all(2)
	card_sb.set_corner_radius_all(10)
	card_sb.content_margin_left = 8.0
	card_sb.content_margin_right = 8.0
	card_sb.content_margin_top = 5.0
	card_sb.content_margin_bottom = 5.0
	card.add_theme_stylebox_override("panel", card_sb)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	card.add_child(vbox)

	var name_lbl := Label.new()
	name_lbl.text = "Lv.%d [%s] %s" % [fighter.mutant_level, fighter.rarity, fighter.character_name]
	name_lbl.add_theme_font_size_override("font_size", 12)
	name_lbl.add_theme_color_override("font_color", _get_element_color(fighter.element).lightened(0.28))
	name_lbl.clip_text = true
	vbox.add_child(name_lbl)

	var stats_lbl := Label.new()
	stats_lbl.text = "%s | %s | SPD %d | ATK %d" % [
		_element_to_short_tag(fighter.element),
		fighter.get_formation_short_tag(),
		fighter.speed,
		fighter.attack
	]
	stats_lbl.add_theme_font_size_override("font_size", 10)
	stats_lbl.add_theme_color_override("font_color", Color("bfd2f2"))
	stats_lbl.clip_text = true
	vbox.add_child(stats_lbl)

	var hp_bar := ProgressBar.new()
	hp_bar.min_value = 0.0
	hp_bar.max_value = float(fighter.max_health)
	hp_bar.value = float(fighter.current_health)
	hp_bar.show_percentage = false
	hp_bar.custom_minimum_size = Vector2(0, 14)

	var hp_bg := StyleBoxFlat.new()
	hp_bg.bg_color = Color("060d18")
	hp_bg.set_corner_radius_all(5)

	var hp_fill := StyleBoxFlat.new()
	hp_fill.bg_color = Color("2ecc71") if is_player else Color("e74c3c")
	hp_fill.set_corner_radius_all(5)

	hp_bar.add_theme_stylebox_override("background", hp_bg)
	hp_bar.add_theme_stylebox_override("fill", hp_fill)
	vbox.add_child(hp_bar)

	var hp_text := Label.new()
	hp_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_text.add_theme_font_size_override("font_size", 10)
	hp_bar.add_child(hp_text)

	var mana_bar := ProgressBar.new()
	mana_bar.min_value = 0.0
	mana_bar.max_value = float(CharacterStats.MAX_MANA)
	mana_bar.value = float(fighter.current_mana)
	mana_bar.show_percentage = false
	mana_bar.custom_minimum_size = Vector2(0, 11)

	var m_bg := StyleBoxFlat.new()
	m_bg.bg_color = Color("080f1f")
	m_bg.set_corner_radius_all(4)

	var m_fill := StyleBoxFlat.new()
	m_fill.bg_color = Color("33ccff")
	m_fill.set_corner_radius_all(4)

	mana_bar.add_theme_stylebox_override("background", m_bg)
	mana_bar.add_theme_stylebox_override("fill", m_fill)
	vbox.add_child(mana_bar)

	var mana_text := Label.new()
	mana_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mana_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mana_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mana_text.add_theme_font_size_override("font_size", 9)
	mana_bar.add_child(mana_text)

	hud_cards[fighter] = {
		"panel": card,
		"stylebox": card_sb,
		"is_player": is_player,
		"stats_lbl": stats_lbl,
		"hp_bar": hp_bar,
		"hp_fill": hp_fill,
		"hp_text": hp_text,
		"mana_bar": mana_bar,
		"mana_text": mana_text
	}
	return card

func _refresh_all_fighter_cards() -> void:
	var active_actor: CharacterStats = turn_manager.get_current_actor() if turn_manager else null

	for fighter in hud_cards.keys():
		var c: CharacterStats = fighter as CharacterStats
		var ui: Dictionary = hud_cards[fighter]
		var hp_bar: ProgressBar = ui["hp_bar"] as ProgressBar
		var hp_txt: Label = ui["hp_text"] as Label
		var mana_bar: ProgressBar = ui["mana_bar"] as ProgressBar
		var mana_txt: Label = ui["mana_text"] as Label
		var stats_lbl: Label = ui["stats_lbl"] as Label
		var sb: StyleBoxFlat = ui["stylebox"] as StyleBoxFlat
		var panel: PanelContainer = ui["panel"] as PanelContainer
		var is_player: bool = bool(ui["is_player"])

		stats_lbl.text = "%s | %s | SPD %d | ATK %d" % [
			_element_to_short_tag(c.element),
			c.get_formation_short_tag(),
			c.speed,
			c.attack
		]

		hp_bar.max_value = float(c.max_health)
		hp_bar.value = float(c.current_health)
		hp_txt.text = "%d / %d HP" % [c.current_health, c.max_health] if c.is_alive() else "DEFEATED"

		mana_bar.value = float(c.current_mana)
		mana_txt.text = "SPECIAL READY!" if c.can_use_special() else "Mana: %d/100" % c.current_mana

		if not c.is_alive():
			panel.modulate = Color(0.50, 0.50, 0.56, 0.70)
			sb.border_color = Color("3a404d")
			sb.set_border_width_all(1)
		elif c == active_actor:
			panel.modulate = Color.WHITE
			sb.border_color = Color("ffd86b")
			sb.set_border_width_all(3)
		else:
			panel.modulate = Color.WHITE
			sb.border_color = Color("3d6ea8") if is_player else Color("8f3b5b")
			sb.set_border_width_all(2)

	_update_action_buttons()

func _update_action_buttons() -> void:
	if not turn_manager or not turn_manager.combat_active:
		if attack_button:
			attack_button.disabled = true
		if special_button:
			special_button.disabled = true
		return

	var actor: CharacterStats = turn_manager.get_current_actor()
	if not actor or _is_animating_turn:
		if attack_button:
			attack_button.disabled = true
		if special_button:
			special_button.disabled = true
		return

	var actor_is_player: bool = turn_manager.is_player_combatant(actor)
	attack_button.disabled = is_auto_battle
	attack_button.text = "Strike (%s)" % actor.character_name if actor_is_player else "Next Enemy Turn (%s)" % actor.character_name

	if actor_is_player and actor.can_use_special() and not is_auto_battle:
		special_button.disabled = false
		special_button.text = "SPECIAL 2.5x! (%s)" % actor.character_name
	else:
		special_button.disabled = true
		special_button.text = "Special (Need 100 Mana)"

# --- SPEED, AUTO-BATTLE & COMBAT EXECUTION ---

func _get_step_delay() -> float:
	return 0.26 if is_double_speed else 0.55

func _on_speed_toggle_pressed() -> void:
	if AudioManager:
		AudioManager.play_button_click()
	is_double_speed = not is_double_speed
	speed_button.text = "Speed: 2x" if is_double_speed else "Speed: 1x"
	if visual_controller:
		visual_controller.set_combat_speed_scale(2.0 if is_double_speed else 1.0)

func _on_auto_toggle_pressed() -> void:
	if AudioManager:
		AudioManager.play_button_click()
	is_auto_battle = not is_auto_battle
	auto_button.text = "Auto: ON" if is_auto_battle else "Auto: OFF"
	_update_action_buttons()
	if is_auto_battle and turn_manager and turn_manager.combat_active and not _is_animating_turn:
		_trigger_auto_step()

func _trigger_auto_step() -> void:
	if not is_auto_battle or not turn_manager or not turn_manager.combat_active or _is_animating_turn:
		return
	var actor: CharacterStats = turn_manager.get_current_actor()
	var auto_special: bool = actor != null and actor.can_use_special()
	_execute_combat_step(auto_special)

func _on_attack_button_pressed() -> void:
	_execute_combat_step(false)

func _on_special_button_pressed() -> void:
	_execute_combat_step(true)

func _execute_combat_step(use_special: bool) -> void:
	if not turn_manager or not turn_manager.combat_active or _is_animating_turn:
		return
	_is_animating_turn = true
	_update_action_buttons()
	turn_manager.execute_turn(use_special)

func _on_round_started(round_number: int, turn_order: Array[CharacterStats]) -> void:
	var order_names: PackedStringArray = PackedStringArray()
	for f in turn_order:
		order_names.append("%s(%d)" % [f.character_name, f.speed])
	_append_log("\n--- Round %d | Speed Order: %s ---" % [round_number, " -> ".join(order_names)])

func _on_turn_ready(active_combatant: CharacterStats, is_player_team: bool) -> void:
	var team_tag: String = "ALLY" if is_player_team else "ENEMY"
	if round_banner_label and turn_manager:
		round_banner_label.text = "Round %d  |  Active Turn: [%s] %s (SPD %d | Mana %d/100)" % [
			turn_manager.current_round,
			team_tag,
			active_combatant.character_name,
			active_combatant.speed,
			active_combatant.current_mana
		]
	_refresh_all_fighter_cards()

func _on_attack_performed(
	attacker: CharacterStats,
	defender: CharacterStats,
	damage: int,
	elemental_mult: float,
	was_special: bool
) -> void:
	# Trigger Impactful Combat VFX Juice:
	# Heavy shake when a Legendary mutant attacks or takes damage (or on Ultimate Special); light shake on normal hits
	var involves_legendary: bool = (
		attacker.rarity.to_lower() == "legendary"
		or defender.rarity.to_lower() == "legendary"
	)
	if involves_legendary or was_special:
		screen_shake(legendary_shake_intensity, legendary_shake_duration)
	else:
		screen_shake(light_shake_intensity, light_shake_duration)

	_trigger_damage_flash(involves_legendary or was_special)

	var side_tag: String = "[Ally]" if turn_manager.is_player_combatant(attacker) else "[Enemy]"
	var move_tag: String = "ULTIMATE SPECIAL (2.5x)" if was_special else "strikes"
	var elem_note: String = ""
	if elemental_mult > 1.05:
		elem_note = " [SUPER EFFECTIVE 1.5x!]"
	elif elemental_mult < 0.95:
		elem_note = " [Resisted 0.5x]"

	_append_log("%s %s %s %s for %d dmg!%s (%d/%d HP)" % [
		side_tag,
		attacker.character_name,
		move_tag,
		defender.character_name,
		damage,
		elem_note,
		defender.current_health,
		defender.max_health
	])
	_refresh_all_fighter_cards()

	await get_tree().create_timer(_get_step_delay()).timeout
	if visual_controller and turn_manager and turn_manager.combat_active:
		visual_controller.reset_living_to_idle()

	_is_animating_turn = false
	_update_action_buttons()

	if is_auto_battle and turn_manager and turn_manager.combat_active:
		await get_tree().create_timer(0.12 if is_double_speed else 0.22).timeout
		_trigger_auto_step()

func _on_combatant_defeated(combatant: CharacterStats, was_player_team: bool) -> void:
	var fallen_side: String = "Ally" if was_player_team else "Enemy"
	_append_log("  >> %s %s has fallen!" % [fallen_side, combatant.character_name])
	_refresh_all_fighter_cards()

func _on_combat_ended(player_won: bool) -> void:
	_is_animating_turn = false
	_update_action_buttons()

	var summary_text: String = ""
	if player_won:
		if AudioManager:
			AudioManager.play_sfx("victory")
		if is_replay_battle:
			round_banner_label.text = "REPLAY VICTORY!"
			summary_text = "Deterministic Seed #%d replayed cleanly.\n(Rewards were already claimed on the original match.)" % (encounter_seed % 100000)
			_append_log("\nREPLAY VICTORY!")
		else:
			var loot: Dictionary = GameManager.record_arena_victory()
			var g_won: int = int(loot.get("gold", 500))
			var gm_won: int = int(loot.get("gems", 2))
			var lg_name: String = str(loot.get("league_name", "Bronze League"))
			round_banner_label.text = "VICTORY! +%d Gold, +%d Gems!" % [g_won, gm_won]
			summary_text = "Arena Wins: %d (%s)\nLoot Earned: +%d Gold  &  +%d Gems!" % [
				GameManager.arena_wins, lg_name, g_won, gm_won
			]
			_append_log("\nVICTORY! Earned +%d Gold & +%d Gems (%s)!" % [g_won, gm_won, lg_name])
	else:
		round_banner_label.text = "DEFEAT!"
		summary_text = "Your squad fell in the Colosseum.\nLevel up, Feed, or Merge Tier 2 Mutants in your Roster — or watch the Battle Replay!"
		_append_log("\nDEFEAT... Your squad fell in the Colosseum.")

	var result_path: String = VICTORY_SCREEN_SCENE_PATH if player_won else DEFEAT_SCREEN_SCENE_PATH
	var result_scene: PackedScene = load(result_path) as PackedScene
	if result_scene:
		var result_instance: CombatResultScreen = result_scene.instantiate() as CombatResultScreen
		add_child(result_instance)
		result_instance.configure_result(player_won, summary_text)
		result_instance.return_to_base_requested.connect(_on_retreat_pressed)
		result_instance.replay_requested.connect(_on_replay_pressed)
	else:
		end_modal.visible = true

func _on_replay_pressed() -> void:
	if AudioManager:
		AudioManager.play_button_click()
	var replay_ctx: Dictionary = {
		"seed": encounter_seed,
		"player_dicts": _initial_player_dicts.duplicate(true),
		"enemy_dicts": _initial_enemy_dicts.duplicate(true)
	}
	var main_node: Node = get_node_or_null("/root/Main")
	if main_node and main_node.has_method("go_to_combat"):
		main_node.go_to_combat(replay_ctx)

func _on_retreat_pressed() -> void:
	if AudioManager:
		AudioManager.play_button_click()
	var main_node: Node = get_node_or_null("/root/Main")
	if main_node and main_node.has_method("go_to_base"):
		main_node.go_to_base()

func _append_log(line: String) -> void:
	if log_label:
		log_label.text += line + "\n"
		var scroll: ScrollContainer = log_label.get_parent() as ScrollContainer
		if scroll and is_inside_tree():
			await get_tree().process_frame
			if is_instance_valid(scroll):
				scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
