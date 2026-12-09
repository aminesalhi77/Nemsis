extends Node

const MUTANTS_DATA_PATH: String = "res://Data/mutants.json"
const GAME_DATA_PATH: String = "res://Data/game_data.json"
const BLACK_KEY_SHADER_PATH: String = "res://Scripts/Shaders/BlackKeyAlpha.gdshader"

const STADIUM_FRAME_COUNT: int = 8
const STADIUM_FLIPBOOK_FPS: float = 10.0
const ARENA_FLOOR_PATH: String = "res://Assets/Environment/ArenaFloor.png"
const REFEREE_SHEET_PATH: String = "res://Assets/Environment/RefereeSheet.png"
const FG_PILLAR_PATH: String = "res://Assets/Environment/Foreground/BrokenStonePillar.png"
const FG_FENCE_PATH: String = "res://Assets/Environment/Foreground/NeonSciFiFence.png"
const MUTANT_SHEETS_DIR: String = "res://Assets/Mutants/Sheets"
const ICON_BURN_PATH: String = "res://Assets/UI/icon_burn.png"
const ICON_FREEZE_PATH: String = "res://Assets/UI/icon_freeze.png"
const ICON_POISON_PATH: String = "res://Assets/UI/icon_poison.png"
const ICON_EXIT_PATH: String = "res://Assets/UI/Icons/Icon_Exit.png"
const ICON_STRIKE_PATH: String = "res://Assets/UI/Icons/Icon_Strike.png"
const ICON_SPECIAL_PATH: String = "res://Assets/UI/Icons/Icon_Special.png"
const ICON_SPEED_PATH: String = "res://Assets/UI/Icons/Icon_Speed.png"
const ICON_AUTO_PATH: String = "res://Assets/UI/Icons/Icon_Auto.png"
const UI_HP_BAR_BG_PATH: String = "res://Assets/UI/UI_HP_Bar_BG.png"
const UI_HP_BAR_FILL_PATH: String = "res://Assets/UI/UI_HP_Bar_Fill.png"
const UI_MANA_BAR_BG_PATH: String = "res://Assets/UI/UI_Mana_Bar_BG.png"
const UI_MANA_BAR_FILL_PATH: String = "res://Assets/UI/UI_Mana_Bar_Fill.png"
const VS_INTRO_SCENE_PATH: String = "res://Scenes/UI/VSIntroScreen.tscn"
const RefereeAnimatorScript = preload("res://Scripts/Managers/RefereeAnimator.gd")

# Layout baseline. Everything on the stage is positioned in this design space and
# the camera is fitted to whatever aspect ratio the device has (16:9 PC, 20:9
# phones, 4:3 tablets), so nothing is ever cut off or letterboxed by layout code.
const DESIGN_SIZE: Vector2 = Vector2(1280.0, 720.0)
const UI_MARGIN: float = 14.0
const UI_SCALE_MIN_WIDTH: float = 1000.0

const PAUSE_MENU_SCENE_PATH: String = "res://Scenes/UI/PauseMenu.tscn"
const VICTORY_SCREEN_SCENE_PATH: String = "res://Scenes/UI/VictoryScreen.tscn"
const DEFEAT_SCREEN_SCENE_PATH: String = "res://Scenes/UI/DefeatScreen.tscn"
const UIManagerScript = preload("res://UIManager.gd")

# Strict Z-Index / Canvas Layer Hierarchy:
# 1. Stadium Flipbook (Bottom): BackgroundCanvas (layer = -10) -> AnimatedBackground (8 frames @ 10 FPS)
# 2. Arena Stage & Referee:     ArenaFloor (z_index = -5), RefereeSprite (8x4 RefereeSheet.png, z_index = -4), PointLight2D x2
# 3. Fighters & Turn Arrow:     PlayerTeamSprites & EnemyTeamSprites (z_index = 0), TurnIndicatorArrow (z_index = 6)
# 4. Foreground & Particles:    ForegroundEnvironment (z_index = 10), ArenaParticles (z_index = 12)
# 5. Cinematic & VFX Flash:     VFXCanvas (layer = 15) -> UltimateDimmer, SpecialAttackLabel, HitFlashOverlay
# 6. Combat UI (Topmost):       CombatUI (layer = 20)

@export_group("Stadium Flipbook & Lighting")
@export var stadium_frames: Array[Texture2D] = []
@export var flipbook_fps: float = STADIUM_FLIPBOOK_FPS
@export var background_pulse_speed: float = 1.15
@export var background_pan_amount: Vector2 = Vector2(10.0, 4.0)
@export var background_zoom_pulse: float = 0.018
## The animated stadium art is 16:9 while the game runs in `canvas_items`/expand
## mode, so on other aspect ratios the backdrop is over-scaled and cropped to
## cover the viewport (same treatment as the main menu background).
@export var background_cover: bool = true
## Extra scale so the slow pan/zoom never reveals an edge at the frame corners.
@export var background_overfill: float = 1.06

@export_group("Combat Camera, Hit-Stop & VFX")
@export var hit_stop_duration: float = 0.05
@export var light_shake_intensity: float = 5.5
@export var light_shake_duration: float = 0.16
@export var legendary_shake_intensity: float = 15.0
@export var legendary_shake_duration: float = 0.34

var turn_manager: TurnManager
var visual_controller: CombatVisualController
var _black_key_material: ShaderMaterial

# Task 1: 8-Frame Flipbook Stadium Background
var animated_background: TextureRect
var _flipbook_timer: float = 0.0
var _flipbook_index: int = 0
var _bg_anim_time: float = 0.0

# Task 2: Arena Floor, Animated 8x4 Referee & Dynamic PointLight2D Stadium Lights
var arena_floor_sprite: Sprite2D
var referee_sprite: RefereeAnimator
var stadium_light_left: PointLight2D
var stadium_light_right: PointLight2D
var _referee_tween: Tween
var _lights_tween_left: Tween
var _lights_tween_right: Tween

# Task 3: Foreground Props & GPUParticles2D
var foreground_environment: Node2D
var arena_particles: GPUParticles2D

# Task 4: Camera, Hit-Stop, Turn Indicator Arrow & Cinematic Ultimate
var combat_camera: Camera2D
var turn_indicator_arrow: Sprite2D
var _arrow_bob_tween: Tween
var target_indicator_arrow: Sprite2D
var _target_arrow_bob_tween: Tween
var current_target: CharacterStats = null
var _has_manual_target_click: bool = false
var _enemy_hitboxes: Dictionary = {} # CharacterStats -> Control
var _portrait_cache: Dictionary = {} # CharacterStats -> AtlasTexture
var hit_flash_overlay: ColorRect
var ultimate_dimmer: ColorRect
var special_attack_banner: Label

var _hp_pulse_time: float = 0.0
var _shake_time_left: float = 0.0
var _shake_duration_total: float = 0.0
var _shake_intensity_current: float = 0.0
var _flash_tween: Tween
var _hit_stop_active: bool = false
var _hit_stop_start_msec: int = 0

var mutants_pool: Array = []
var game_data: Dictionary = {}

var player_animators: Array[CombatSpriteAnimator] = []
var enemy_animators: Array[CombatSpriteAnimator] = []

# Floating MGG Overhead Fighter Bars (CharacterStats -> Dictionary)
var floating_bars: Dictionary = {}

# Battle Replay & Deterministic Encounter State
var encounter_seed: int = 0
var is_replay_battle: bool = false
var _initial_player_dicts: Array[Dictionary] = []
var _initial_enemy_dicts: Array[Dictionary] = []

# Speed & Auto-Battle Controls
var is_double_speed: bool = false
var is_auto_battle: bool = false

# MGG-Style Minimalist Combat UI Nodes
var turn_order_hbox: HBoxContainer
var round_badge_label: Label
var league_banner_label: Label
var attack_button: Button
var special_button: Button
var speed_button: Button
var auto_button: Button
var exit_button: Button
var flex_button: Button

var end_modal: PanelContainer
var end_title_label: Label
var end_summary_label: Label
var replay_button: Button
var return_base_button: Button

var _is_animating_turn: bool = false

# --- Presentation queue -------------------------------------------------------
# Combat rules resolve instantly (damage + death + end-of-match are decided in
# TurnManager). The scene defers *showing* those outcomes until the choreography
# that caused them has finished, so enemies no longer die during the wind-up and
# the result screen waits for the killing blow.
var _presentation_busy: bool = false
var _match_over: bool = false
var _player_won: bool = false
var _pending_defeats: Array[CharacterStats] = []
# HP shown on the overhead cards. Lags behind the rules while a blow is being
# animated, so the bar drains on the contact frame instead of before it.
var _presentation_hp: Dictionary = {}
var _result_shown: bool = false

# --- Responsive layout --------------------------------------------------------
var _stage_scale: float = 1.0
var _stage: Node2D = null
var _ui_root: Control = null
var _ui_scale: float = 1.0
var _viewport_size: Vector2 = DESIGN_SIZE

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

func _exit_tree() -> void:
	# Always restore Engine.time_scale to 1.0 when leaving CombatScene
	Engine.time_scale = 1.0

func _ready() -> void:
	Engine.time_scale = 1.0
	_ensure_data_loaded()
	_init_black_key_shader()

	# All world-space nodes live under `_stage` so one transform can fit them to
	# any screen size. Loose nodes already in the scene file are re-parented.
	_stage = get_node_or_null("CombatStage") as Node2D
	if _stage == null:
		_stage = Node2D.new()
		_stage.name = "CombatStage"
		add_child(_stage)
	# Rows are authored back-to-front, so let vertical position decide draw order:
	# a back-row fighter is never drawn over a front-row one.
	_stage.y_sort_enabled = true
	_viewport_size = get_viewport().get_visible_rect().size
	if _viewport_size.x <= 0.0:
		_viewport_size = DESIGN_SIZE
	get_viewport().size_changed.connect(_on_viewport_resized)

	var rng := RandomNumberGenerator.new()
	if not is_replay_battle or encounter_seed == 0:
		rng.randomize()
		encounter_seed = int(rng.seed)
	else:
		rng.seed = encounter_seed
	seed(encounter_seed)

	# 1. Task 1: 8-Frame Flipbook Stadium Background (layer = -10)
	_setup_animated_stadium_flipbook()

	# 2. Task 4 Camera & VFX overlays (layer = 15)
	_setup_camera_and_vfx()
	_reparent_stage_nodes()

	# 3. Task 2: Arena Floor (z_index = -5), Referee (bobbing Tween), and Dynamic PointLight2Ds
	_setup_arena_floor_referee_and_lights()

	# 4. Draft or Restore Deterministic 3v3 Rosters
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

	# 5. Arrange Staggered 3v3 Fighters (Vanguard, Center, Flank facing each other at z_index = 0)
	_setup_team_sprites(p_team, e_team)

	# 6. Task 4: Bouncing Turn Indicator Arrow + Manual Target Red Arrow (#EF4444)
	_setup_turn_indicator_arrow()
	_setup_target_indicator_arrow()

	# 6b. Move world nodes under the responsive stage (transform applied later,
	# once animators and overhead bars exist).
	_reparent_stage_nodes()

	# 7. Task 3: Static Left/Right Foreground Props (z_index = 10) + Top GPUParticles2D Embers/Confetti
	_setup_static_foreground_and_particles()

	# 8. Configure TurnManager
	turn_manager = get_node_or_null("TurnManager") as TurnManager
	if not turn_manager:
		turn_manager = TurnManager.new()
		turn_manager.name = "TurnManager"
		add_child(turn_manager)

	turn_manager.player_team = p_team
	turn_manager.enemy_team = e_team
	current_target = turn_manager.get_first_alive(e_team)
	_has_manual_target_click = false

	# 9. Bind CombatVisualController (driven explicitly so Melee lunge & Ranged projectile sync with impact!)
	visual_controller = get_node_or_null("VisualController") as CombatVisualController
	if not visual_controller:
		visual_controller = CombatVisualController.new()
		visual_controller.name = "VisualController"
		add_child(visual_controller)

	visual_controller.manual_attack_choreography = true
	visual_controller.bind_teams(turn_manager, player_animators, enemy_animators)
	# Honour the Battle Speed setting from the first frame, not just after the
	# in-combat 2x toggle is touched.
	visual_controller.set_combat_speed_scale(_presentation_scale())
	if referee_sprite:
		referee_sprite.fps = 8.0 * _presentation_scale()

	# 9b. Everything exists now: fit the stage + HUD to the real screen size.
	_apply_responsive_layout()
	_relayout_floating_bars()

	# 10. Build MGG-Style Combat UI (Topmost Layer: layer = 20)
	_setup_combat_ui(p_team, e_team)
	_apply_auto_battle_setting()

	# 11. Connect TurnManager signals & run 2-second VS Intro Screen before fight begins!
	turn_manager.round_started.connect(_on_round_started)
	turn_manager.turn_ready.connect(_on_turn_ready)
	turn_manager.turn_ended_without_attack.connect(_on_turn_ended_without_attack)
	turn_manager.mana_changed.connect(func(_c: CharacterStats, _m: int): _refresh_all_fighter_cards())
	turn_manager.status_effects_changed.connect(func(_c: CharacterStats): _refresh_all_fighter_cards())
	turn_manager.status_effect_triggered.connect(_on_status_effect_triggered)
	turn_manager.attack_performed.connect(_on_attack_performed)
	turn_manager.combatant_defeated.connect(_on_combatant_defeated)
	turn_manager.combat_ended.connect(_on_combat_ended)

	_is_animating_turn = true
	_update_action_buttons()
	if ResourceLoader.exists(VS_INTRO_SCENE_PATH):
		var vs_scene: PackedScene = load(VS_INTRO_SCENE_PATH) as PackedScene
		if vs_scene:
			var vs_intro: VSIntroScreen = vs_scene.instantiate() as VSIntroScreen
			add_child(vs_intro)
			await vs_intro.play_vs_intro(p_team, e_team, 2.0)

	_is_animating_turn = false
	turn_manager.start_combat()
	_refresh_target_indicator_arrow()
	_refresh_all_fighter_cards()

func _on_viewport_resized() -> void:
	if not is_inside_tree():
		return
	_apply_responsive_layout()
	_relayout_floating_bars()
	_apply_end_modal_layout()
	_refresh_target_indicator_arrow()

## Keeps the victory/defeat panel inside the screen on every aspect ratio.
func _apply_end_modal_layout() -> void:
	if end_modal == null or not is_instance_valid(end_modal):
		return
	var ui_size: Vector2 = _viewport_size / maxf(0.05, _ui_scale)
	var width: float = clampf(ui_size.x - 40.0, 300.0, 520.0)
	var height: float = clampf(ui_size.y - 60.0, 220.0, 300.0)
	end_modal.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	end_modal.offset_left = -width * 0.5
	end_modal.offset_right = width * 0.5
	end_modal.offset_top = -height * 0.5
	end_modal.offset_bottom = height * 0.5
	# Two 195px buttons side by side need ~400px; stack them on narrow screens.
	var narrow: bool = width < 420.0
	if replay_button and return_base_button:
		var row: Node = replay_button.get_parent()
		if row is HBoxContainer:
			(row as HBoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
		var btn_w: float = 195.0 if not narrow else width - 60.0
		replay_button.custom_minimum_size = Vector2(btn_w, 44.0)
		return_base_button.custom_minimum_size = Vector2(btn_w, 44.0)

## Fits the 1280x720 design space into the real viewport in both axes. Because the
## scale is uniform the fighters are never distorted; the extra area on ultra-wide
## or 4:3 screens simply shows more arena.
func _apply_responsive_layout() -> void:
	var live_vp: Vector2 = get_viewport().get_visible_rect().size
	if live_vp.x > 0.0 and live_vp.y > 0.0:
		_viewport_size = live_vp
	if _viewport_size == Vector2.ZERO:
		return
	_stage_scale = minf(_viewport_size.x / DESIGN_SIZE.x, _viewport_size.y / DESIGN_SIZE.y)
	_stage_scale = maxf(_stage_scale, 0.05)
	if _stage:
		_stage.scale = Vector2(_stage_scale, _stage_scale)
		_stage.position = (_viewport_size - DESIGN_SIZE * _stage_scale) * 0.5
	if combat_camera and not _is_animating_turn:
		combat_camera.position = _viewport_size * 0.5
	# Scale HUD uniformly using the smaller viewport axis so neither ultra-wide
	# phones (e.g. 2400x1080) nor short screens ever clip the 3-card side columns
	# or collide the bottom action bar with UTIL / RETREAT.
	var fit_scale: float = minf(_viewport_size.x / DESIGN_SIZE.x, _viewport_size.y / DESIGN_SIZE.y)
	_ui_scale = clampf(fit_scale, 0.55, 1.50)
	if _ui_root:
		_ui_root.pivot_offset = Vector2.ZERO
		_ui_root.scale = Vector2(_ui_scale, _ui_scale)
		var ui_size: Vector2 = _viewport_size / _ui_scale
		_ui_root.size = ui_size
		_layout_combat_hud_regions(ui_size)

func _layout_combat_hud_regions(ui_size: Vector2) -> void:
	if _ui_root == null:
		return
	var narrow_hud: bool = ui_size.x < 980.0
	var action_center: Control = _ui_root.get_node_or_null("BottomCenterActions") as Control
	var util_row: Control = _ui_root.get_node_or_null("BottomLeftUtils") as Control
	var retreat_row: Control = _ui_root.get_node_or_null("BottomRightRetreat") as Control
	var top_center: Control = _ui_root.get_node_or_null("TurnOrderCenter") as Control
	var p_cards: Control = _ui_root.get_node_or_null("PlayerCards") as Control
	var e_cards: Control = _ui_root.get_node_or_null("EnemyCards") as Control

	# On narrow portrait phones (`ui_size.x < 980`), stack the primary STRIKE / FLEX /
	# SPECIAL row cleanly above the bottom-left speed/auto row and bottom-right RETREAT.
	if action_center:
		action_center.offset_top = -126.0 if narrow_hud else -72.0
		action_center.offset_bottom = -64.0 if narrow_hud else -10.0
	if attack_button:
		attack_button.custom_minimum_size = Vector2(184.0 if narrow_hud else 226.0, 50.0 if narrow_hud else 54.0)
	if flex_button:
		flex_button.custom_minimum_size = Vector2(88.0 if narrow_hud else 104.0, 50.0 if narrow_hud else 54.0)
	if special_button:
		special_button.custom_minimum_size = Vector2(184.0 if narrow_hud else 226.0, 50.0 if narrow_hud else 54.0)
	if util_row:
		util_row.offset_top = -54.0
		util_row.offset_bottom = -12.0
	if retreat_row:
		retreat_row.offset_top = -58.0 if narrow_hud else -62.0
		retreat_row.offset_bottom = -12.0

	# Keep TurnOrderCenter below ExitDoorButton on narrow screens so they never collide.
	if top_center:
		top_center.offset_top = 60.0 if ui_size.x < 760.0 else 6.0
		top_center.offset_bottom = 162.0 if ui_size.x < 760.0 else 108.0
	var card_top: float = 170.0 if ui_size.x < 760.0 else 150.0
	var card_w: float = 176.0 if narrow_hud else SIDE_CARD_W
	if p_cards:
		p_cards.offset_top = card_top
		p_cards.offset_right = 10.0 + card_w
	if e_cards:
		e_cards.offset_top = card_top
		e_cards.offset_left = -card_w - 10.0
	for entry in _side_card_panels:
		var pnl: PanelContainer = entry.get("panel", null) as PanelContainer
		if pnl:
			pnl.custom_minimum_size = Vector2(card_w, 76.0 if narrow_hud else SIDE_CARD_H)

func _process(delta: float) -> void:
	# Wall-clock watchdog (Time.get_ticks_msec()): never allow hit-stop to hold Engine.time_scale < 1.0 beyond 120ms!
	if Engine.time_scale < 1.0 or _hit_stop_active:
		var now_ms: int = Time.get_ticks_msec()
		if _hit_stop_start_msec <= 0 or (now_ms - _hit_stop_start_msec) > 120:
			Engine.time_scale = 1.0
			_hit_stop_active = false
			_hit_stop_start_msec = 0

	var vp_now: Vector2 = get_viewport().get_visible_rect().size
	if vp_now != _viewport_size and vp_now.x > 0.0 and vp_now.y > 0.0:
		_on_viewport_resized()

	_update_stadium_flipbook(delta)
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

func _init_black_key_shader() -> void:
	# Art is alpha-baked offline (Scripts/tools/bake_mutant_sheets.py), so the
	# chroma-key shader is no longer needed here. Kept as a no-op so older scenes
	# and any remaining runtime-keyed art keep working.
	_black_key_material = null

# --- TASK 1: THE 8-FRAME ANIMATED STADIUM (10 FPS Full-Screen Flipbook) ---

func _setup_animated_stadium_flipbook() -> void:
	if stadium_frames.is_empty():
		for i in range(1, STADIUM_FRAME_COUNT + 1):
			var frame_path: String = "res://Assets/Environment/Stadium_Frame_%d.png" % i
			if ResourceLoader.exists(frame_path):
				var tex: Texture2D = load(frame_path) as Texture2D
				if tex:
					stadium_frames.append(tex)

	var bg_canvas: CanvasLayer = get_node_or_null("BackgroundCanvas") as CanvasLayer
	if not bg_canvas:
		bg_canvas = CanvasLayer.new()
		bg_canvas.name = "BackgroundCanvas"
		add_child(bg_canvas)
	bg_canvas.layer = -10

	animated_background = bg_canvas.get_node_or_null("AnimatedBackground") as TextureRect
	if not animated_background:
		animated_background = TextureRect.new()
		animated_background.name = "AnimatedBackground"
		bg_canvas.add_child(animated_background)

	animated_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	animated_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	animated_background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if background_cover else TextureRect.STRETCH_SCALE
	animated_background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	animated_background.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if not stadium_frames.is_empty():
		_flipbook_index = 0
		animated_background.texture = stadium_frames[0]

func _update_stadium_flipbook(delta: float) -> void:
	if not animated_background:
		return

	# Advance 8-frame flipbook at 10 FPS (0.10s per frame)
	if not stadium_frames.is_empty():
		var eff_fps: float = maxf(1.0, flipbook_fps)
		_flipbook_timer += delta * eff_fps
		if _flipbook_timer >= 1.0:
			var steps: int = int(floor(_flipbook_timer))
			_flipbook_timer -= float(steps)
			_flipbook_index = (_flipbook_index + steps) % stadium_frames.size()
			animated_background.texture = stadium_frames[_flipbook_index]

	# Subtle camera breathing on the full-screen TextureRect. The overscan grows
	# with the aspect difference so a 20:9 phone never reveals the image edges.
	var vp_size: Vector2 = _viewport_size
	var aspect: float = (vp_size.x / maxf(1.0, vp_size.y)) / (16.0 / 9.0)
	var base_overscan: float = maxf(1.06, aspect * 1.04)
	animated_background.pivot_offset = vp_size * 0.5
	var pulse_zoom: float = base_overscan + sin(_bg_anim_time * 0.75) * background_zoom_pulse
	animated_background.scale = Vector2(pulse_zoom, pulse_zoom)
	animated_background.position = Vector2(
		sin(_bg_anim_time * 0.50) * background_pan_amount.x,
		cos(_bg_anim_time * 0.38) * background_pan_amount.y
	)

# --- TASK 2: ARENA FLOOR (z = -5), FLOATING REFEREE & DYNAMIC POINTLIGHT2D STADIUM LIGHTS ---

func _setup_arena_floor_referee_and_lights() -> void:
	var center_x: float = DESIGN_SIZE.x * 0.5

	# 1. 2D Perspective Arena Floor (z_index = -5)
	arena_floor_sprite = get_node_or_null("ArenaFloor") as Sprite2D
	if not arena_floor_sprite:
		arena_floor_sprite = Sprite2D.new()
		arena_floor_sprite.name = "ArenaFloor"
		add_child(arena_floor_sprite)

	arena_floor_sprite.z_index = -5
	arena_floor_sprite.z_as_relative = false

	if ResourceLoader.exists(ARENA_FLOOR_PATH):
		var floor_tex: Texture2D = load(ARENA_FLOOR_PATH) as Texture2D
		if floor_tex:
			arena_floor_sprite.texture = floor_tex
			var target_w: float = maxf(960.0, DESIGN_SIZE.x * 0.88)
			var f_scale: float = target_w / maxf(1.0, float(floor_tex.get_width()))
			arena_floor_sprite.scale = Vector2(f_scale, f_scale * 0.92)
			# Sprite origin is the floor texture's centre; keep the horizon band behind
			# the referee (y≈150) and the front row feet (y≈424-492).
			arena_floor_sprite.position = Vector2(center_x, 330.0)

	# 2. Animated 8x4 Fantasy Referee / Announcer (RefereeSheet.png, hframes=8, vframes=4, z_index = -4)
	var existing_ref: Node = get_node_or_null("RefereeSprite")
	if existing_ref and not (existing_ref is RefereeAnimator):
		existing_ref.free()
		existing_ref = null

	referee_sprite = existing_ref as RefereeAnimator
	if not referee_sprite:
		referee_sprite = RefereeAnimatorScript.new()
		referee_sprite.name = "RefereeSprite"
		add_child(referee_sprite)

	referee_sprite.z_index = -4
	referee_sprite.z_as_relative = false
	referee_sprite.hframes = 8
	referee_sprite.vframes = 4

	var ref_base_y: float = 150.0
	if ResourceLoader.exists(REFEREE_SHEET_PATH):
		var ref_sheet: Texture2D = load(REFEREE_SHEET_PATH) as Texture2D
		if ref_sheet:
			referee_sprite.sprite_sheet = ref_sheet
			referee_sprite.texture = ref_sheet
			var frame_h: float = maxf(1.0, float(ref_sheet.get_height()) / 4.0)
			var desired_ref_h: float = 132.0
			var r_scale: float = desired_ref_h / frame_h
			referee_sprite.scale = Vector2(r_scale, r_scale)
	referee_sprite.position = Vector2(center_x, ref_base_y)

	if _referee_tween and _referee_tween.is_valid():
		_referee_tween.kill()
	_referee_tween = create_tween().set_loops()
	_referee_tween.tween_property(referee_sprite, "position:y", ref_base_y - 14.0, 1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_referee_tween.tween_property(referee_sprite, "position:y", ref_base_y + 8.0, 1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# 3. Two Dynamic PointLight2D Stadium Floodlights with Looping Energy Pulse Tweens
	var light_tex: GradientTexture2D = _create_radial_light_texture()

	stadium_light_left = get_node_or_null("StadiumLightLeft") as PointLight2D
	if not stadium_light_left:
		stadium_light_left = PointLight2D.new()
		stadium_light_left.name = "StadiumLightLeft"
		add_child(stadium_light_left)
	stadium_light_left.texture = light_tex
	stadium_light_left.texture_scale = 4.2
	stadium_light_left.color = Color(0.42, 0.88, 1.0, 1.0)
	stadium_light_left.energy = 0.65
	stadium_light_left.position = Vector2(180.0, 95.0)
	stadium_light_left.range_layer_min = -15
	stadium_light_left.range_layer_max = 12

	stadium_light_right = get_node_or_null("StadiumLightRight") as PointLight2D
	if not stadium_light_right:
		stadium_light_right = PointLight2D.new()
		stadium_light_right.name = "StadiumLightRight"
		add_child(stadium_light_right)
	stadium_light_right.texture = light_tex
	stadium_light_right.texture_scale = 4.2
	stadium_light_right.color = Color(0.88, 0.45, 1.0, 1.0)
	stadium_light_right.energy = 0.65
	stadium_light_right.position = Vector2(DESIGN_SIZE.x - 180.0, 95.0)
	stadium_light_right.range_layer_min = -15
	stadium_light_right.range_layer_max = 12

	if _lights_tween_left and _lights_tween_left.is_valid():
		_lights_tween_left.kill()
	_lights_tween_left = create_tween().set_loops()
	_lights_tween_left.tween_property(stadium_light_left, "energy", 1.45, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_lights_tween_left.tween_property(stadium_light_left, "energy", 0.45, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	if _lights_tween_right and _lights_tween_right.is_valid():
		_lights_tween_right.kill()
	_lights_tween_right = create_tween().set_loops()
	_lights_tween_right.tween_property(stadium_light_right, "energy", 0.45, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_lights_tween_right.tween_property(stadium_light_right, "energy", 1.50, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _create_radial_light_texture() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var gtex := GradientTexture2D.new()
	gtex.width = 256
	gtex.height = 256
	gtex.fill = GradientTexture2D.FILL_RADIAL
	gtex.fill_from = Vector2(0.5, 0.5)
	gtex.fill_to = Vector2(0.5, 0.0)
	gtex.gradient = grad
	return gtex

# --- TASK 3: STATIC FOREGROUND PROPS (z = 10) & ENVIRONMENT GPUPARTICLES2D ---

func _setup_static_foreground_and_particles() -> void:
	var vp_w: float = DESIGN_SIZE.x
	var vp_h: float = DESIGN_SIZE.y

	foreground_environment = get_node_or_null("ForegroundEnvironment") as Node2D
	if not foreground_environment:
		foreground_environment = Node2D.new()
		foreground_environment.name = "ForegroundEnvironment"
		add_child(foreground_environment)

	foreground_environment.z_index = 10
	foreground_environment.z_as_relative = false

	for child in foreground_environment.get_children():
		child.queue_free()

	# Far-Left Static Prop: Broken Stone Pillar (z_index = 10)
	if ResourceLoader.exists(FG_PILLAR_PATH):
		var pillar_tex: Texture2D = load(FG_PILLAR_PATH) as Texture2D
		if pillar_tex:
			var left_pillar := Sprite2D.new()
			left_pillar.name = "LeftBrokenPillar"
			left_pillar.texture = pillar_tex
			if _black_key_material:
				left_pillar.material = _black_key_material
			var p_scale: float = 250.0 / maxf(1.0, float(pillar_tex.get_height()))
			left_pillar.scale = Vector2(p_scale, p_scale)
			left_pillar.position = Vector2(68.0, vp_h - 145.0)
			left_pillar.modulate = Color(0.86, 0.90, 0.98, 0.95)
			foreground_environment.add_child(left_pillar)

	# Far-Right Static Prop: Neon Sci-Fi Fence (z_index = 10)
	if ResourceLoader.exists(FG_FENCE_PATH):
		var fence_tex: Texture2D = load(FG_FENCE_PATH) as Texture2D
		if fence_tex:
			var right_fence := Sprite2D.new()
			right_fence.name = "RightNeonFence"
			right_fence.texture = fence_tex
			if _black_key_material:
				right_fence.material = _black_key_material
			var f_scale: float = 225.0 / maxf(1.0, float(fence_tex.get_width()))
			right_fence.scale = Vector2(f_scale, f_scale)
			right_fence.flip_h = true
			right_fence.position = Vector2(vp_w - 92.0, vp_h - 125.0)
			right_fence.modulate = Color(0.90, 0.90, 1.0, 0.95)
			foreground_environment.add_child(right_fence)

	# Top-of-Screen GPUParticles2D: Slow-Falling Glowing Embers & Arena Sparks
	arena_particles = get_node_or_null("ArenaParticles") as GPUParticles2D
	if not arena_particles:
		arena_particles = GPUParticles2D.new()
		arena_particles.name = "ArenaParticles"
		add_child(arena_particles)

	arena_particles.z_index = 12
	arena_particles.z_as_relative = false
	# Embers drift down from the top of the stage; the emitter sits above the
	# frame so the first particles enter already flowing.
	arena_particles.position = Vector2(vp_w * 0.5, 96.0)
	arena_particles.amount = 44
	arena_particles.lifetime = 6.5
	arena_particles.preprocess = 2.0
	arena_particles.texture = _create_ember_particle_texture()

	var p_mat := ParticleProcessMaterial.new()
	p_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p_mat.emission_box_extents = Vector3(vp_w * 0.55, 8.0, 1.0)
	p_mat.direction = Vector3(0.15, 1.0, 0.0)
	p_mat.spread = 22.0
	p_mat.initial_velocity_min = 32.0
	p_mat.initial_velocity_max = 68.0
	p_mat.gravity = Vector3(6.0, 14.0, 0.0)
	p_mat.scale_min = 0.45
	p_mat.scale_max = 1.15

	var color_ramp := Gradient.new()
	color_ramp.colors = PackedColorArray([
		Color(0.45, 0.95, 1.0, 0.0),
		Color(1.0, 0.78, 0.32, 0.88),
		Color(0.95, 0.42, 1.0, 0.80),
		Color(0.45, 0.95, 1.0, 0.0)
	])
	color_ramp.offsets = PackedFloat32Array([0.0, 0.22, 0.72, 1.0])
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = color_ramp
	p_mat.color_ramp = ramp_tex

	arena_particles.process_material = p_mat
	arena_particles.emitting = true

func _create_ember_particle_texture() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	grad.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	var tex := GradientTexture2D.new()
	tex.width = 14
	tex.height = 14
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.gradient = grad
	return tex

# --- TASK 4: CAMERA2D, HIT-STOP, BOUNCING TURN ARROW & CINEMATIC ULTIMATES ---

func _setup_camera_and_vfx() -> void:
	var vp_size: Vector2 = _viewport_size if _viewport_size.x > 0.0 else DESIGN_SIZE

	combat_camera = get_node_or_null("CombatCamera") as Camera2D
	if not combat_camera:
		combat_camera = Camera2D.new()
		combat_camera.name = "CombatCamera"
		add_child(combat_camera)

	# Center-anchored Camera2D so zooming onto an attacker during Cinematic Ultimates focuses cleanly!
	combat_camera.anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
	combat_camera.position = vp_size * 0.5
	combat_camera.zoom = Vector2.ONE
	combat_camera.offset = Vector2.ZERO
	combat_camera.enabled = true
	combat_camera.make_current()

	var vfx_canvas: CanvasLayer = get_node_or_null("VFXCanvas") as CanvasLayer
	if not vfx_canvas:
		vfx_canvas = CanvasLayer.new()
		vfx_canvas.name = "VFXCanvas"
		add_child(vfx_canvas)
	vfx_canvas.layer = 15

	# Cinematic Ultimate Dimmer ColorRect
	ultimate_dimmer = vfx_canvas.get_node_or_null("UltimateDimmer") as ColorRect
	if not ultimate_dimmer:
		ultimate_dimmer = ColorRect.new()
		ultimate_dimmer.name = "UltimateDimmer"
		vfx_canvas.add_child(ultimate_dimmer)
	ultimate_dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ultimate_dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ultimate_dimmer.color = Color(0.02, 0.0, 0.08, 0.0)

	# Cinematic "SPECIAL ATTACK!" Banner Label
	special_attack_banner = vfx_canvas.get_node_or_null("SpecialAttackLabel") as Label
	if not special_attack_banner:
		special_attack_banner = Label.new()
		special_attack_banner.name = "SpecialAttackLabel"
		vfx_canvas.add_child(special_attack_banner)
	special_attack_banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	special_attack_banner.offset_top = 128.0
	special_attack_banner.offset_bottom = 210.0
	special_attack_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	special_attack_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	special_attack_banner.text = "⚡ SPECIAL ATTACK! ⚡"
	special_attack_banner.add_theme_font_size_override("font_size", 48)
	special_attack_banner.add_theme_color_override("font_color", Color("ffd86b"))
	special_attack_banner.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.96))
	special_attack_banner.add_theme_constant_override("shadow_offset_x", 3)
	special_attack_banner.add_theme_constant_override("shadow_offset_y", 4)
	special_attack_banner.visible = false

	hit_flash_overlay = vfx_canvas.get_node_or_null("HitFlashOverlay") as ColorRect
	if not hit_flash_overlay:
		hit_flash_overlay = ColorRect.new()
		hit_flash_overlay.name = "HitFlashOverlay"
		vfx_canvas.add_child(hit_flash_overlay)

	hit_flash_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hit_flash_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hit_flash_overlay.color = Color(1.0, 1.0, 1.0, 0.0)

func _setup_turn_indicator_arrow() -> void:
	turn_indicator_arrow = get_node_or_null("TurnIndicatorArrow") as Sprite2D
	if not turn_indicator_arrow:
		turn_indicator_arrow = Sprite2D.new()
		turn_indicator_arrow.name = "TurnIndicatorArrow"
		add_child(turn_indicator_arrow)

	turn_indicator_arrow.z_index = 6
	turn_indicator_arrow.z_as_relative = false
	turn_indicator_arrow.texture = _create_turn_arrow_texture()
	turn_indicator_arrow.visible = false
	if _stage and turn_indicator_arrow.get_parent() != _stage:
		turn_indicator_arrow.reparent(_stage, true)

func _setup_target_indicator_arrow() -> void:
	target_indicator_arrow = get_node_or_null("TargetIndicatorArrow") as Sprite2D
	if not target_indicator_arrow:
		target_indicator_arrow = Sprite2D.new()
		target_indicator_arrow.name = "TargetIndicatorArrow"
		add_child(target_indicator_arrow)

	target_indicator_arrow.z_index = 8
	target_indicator_arrow.z_as_relative = false
	target_indicator_arrow.texture = _create_target_arrow_texture()
	target_indicator_arrow.visible = false
	if _stage and target_indicator_arrow.get_parent() != _stage:
		target_indicator_arrow.reparent(_stage, true)

func _create_target_arrow_texture() -> ImageTexture:
	var w: int = 34
	var h: int = 26
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var half: float = float(w - 1) * 0.5
	for y in range(h):
		var row_ratio: float = float(y) / float(h - 1)
		var max_dx: float = (1.0 - row_ratio) * half
		for x in range(w):
			var dx: float = absf(float(x) - half)
			if dx <= max_dx:
				var is_border: bool = (dx >= max_dx - 2.0) or (y <= 2)
				var col: Color = Color.WHITE if is_border else Color("EF4444")
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

func select_enemy_target(enemy_fighter: CharacterStats) -> void:
	if not enemy_fighter or not enemy_fighter.is_alive():
		return
	if turn_manager and not turn_manager.enemy_team.has(enemy_fighter):
		return
	current_target = enemy_fighter
	_has_manual_target_click = true
	if AudioManager:
		AudioManager.play_button_click()
	_refresh_target_indicator_arrow()
	_refresh_all_fighter_cards()
	_update_action_buttons()

func _ensure_valid_current_target() -> void:
	if not turn_manager:
		current_target = null
		_has_manual_target_click = false
		return
	if current_target and current_target.is_alive() and turn_manager.enemy_team.has(current_target):
		return
	_has_manual_target_click = false
	current_target = turn_manager.get_first_alive(turn_manager.enemy_team)

func _refresh_target_indicator_arrow() -> void:
	if not target_indicator_arrow:
		return

	if not turn_manager or not turn_manager.combat_active:
		target_indicator_arrow.visible = false
		return

	# Red bouncing target arrow ONLY appears above the enemy the player specifically clicked on!
	if not _has_manual_target_click or not current_target or not current_target.is_alive():
		if _target_arrow_bob_tween and _target_arrow_bob_tween.is_valid():
			_target_arrow_bob_tween.kill()
		target_indicator_arrow.visible = false
		return

	var slot_root: Node2D = visual_controller.get_slot_root_for(current_target) if visual_controller else null
	var anim: CombatSpriteAnimator = visual_controller.get_animator_for(current_target) if visual_controller else null
	var anchor_node: Node2D = slot_root if slot_root else anim
	if not anchor_node:
		target_indicator_arrow.visible = false
		return

	target_indicator_arrow.visible = true
	target_indicator_arrow.modulate = Color.WHITE
	var head_h: float = _get_fighter_visual_height(current_target)
	# The arrow lives inside the scaled stage, so anchor it in stage-local space
	# (using global_position here would misplace it at any scale other than 1.0).
	var anchor_local: Vector2 = anchor_node.global_position
	if _stage and is_instance_valid(_stage):
		anchor_local = _stage.to_local(anchor_node.global_position)
	var base_pos: Vector2 = anchor_local + Vector2(0.0, -(head_h + 62.0))

	if _target_arrow_bob_tween and _target_arrow_bob_tween.is_valid():
		_target_arrow_bob_tween.kill()

	target_indicator_arrow.position = base_pos
	_target_arrow_bob_tween = create_tween().set_loops()
	_target_arrow_bob_tween.tween_property(target_indicator_arrow, "position:y", base_pos.y - 10.0, 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_target_arrow_bob_tween.tween_property(target_indicator_arrow, "position:y", base_pos.y + 4.0, 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _get_fighter_visual_height(fighter: CharacterStats) -> float:
	if not fighter:
		return 118.0
	# Prefer the measured silhouette of the actual art, so bars and arrows sit on
	# the real head instead of a per-tier guess.
	if visual_controller:
		var anim: CombatSpriteAnimator = visual_controller.get_animator_for(fighter)
		if anim and is_instance_valid(anim):
			var measured: float = anim.get_visual_height()
			if measured > 8.0:
				return measured
	var base_h: float = 132.0 if fighter.tier >= 2 else 116.0
	if fighter.is_boss:
		base_h *= 1.38
	return base_h

## Re-anchors every overhead HP/mana card after a resize or scale change.
func _relayout_floating_bars() -> void:
	if not visual_controller:
		return
	for fighter in floating_bars.keys():
		var ui: Dictionary = floating_bars[fighter]
		var holder: Node2D = ui.get("anchor") as Node2D
		if holder == null or not is_instance_valid(holder):
			continue
		var head_h: float = _get_fighter_visual_height(fighter as CharacterStats)
		holder.position = Vector2(0.0, -(head_h + 10.0))
		holder.scale = Vector2.ONE / maxf(0.05, _stage_scale)

func _create_turn_arrow_texture() -> ImageTexture:
	var w: int = 36
	var h: int = 28
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var half: float = float(w - 1) * 0.5
	for y in range(h):
		var row_ratio: float = float(y) / float(h - 1)
		var max_dx: float = (1.0 - row_ratio) * half
		for x in range(w):
			var dx: float = absf(float(x) - half)
			if dx <= max_dx:
				var is_border: bool = (dx >= max_dx - 2.0) or (y <= 2)
				var col: Color = Color("fff6c4") if is_border else Color("ffd23f")
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

func _move_turn_arrow_to_actor(actor: CharacterStats, is_player_team: bool) -> void:
	if not turn_indicator_arrow or not visual_controller or not actor or not actor.is_alive():
		if turn_indicator_arrow:
			turn_indicator_arrow.visible = false
		return

	var slot_root: Node2D = visual_controller.get_slot_root_for(actor)
	var anim: CombatSpriteAnimator = visual_controller.get_animator_for(actor)
	var anchor_node: Node2D = slot_root if slot_root else anim
	if not anchor_node:
		turn_indicator_arrow.visible = false
		return

	# Gold/Cyan bouncing turn arrow ONLY appears above the active unit's head!
	turn_indicator_arrow.visible = true
	turn_indicator_arrow.modulate = Color("63F2FF") if is_player_team else Color("FFD86B")
	var head_h: float = _get_fighter_visual_height(actor)
	# Offset slightly sideways if both Turn Arrow and Target Arrow are on the exact same enemy so neither overlaps!
	var x_nudge: float = -18.0 if (not is_player_team and _has_manual_target_click and actor == current_target) else 0.0
	var anchor_local: Vector2 = anchor_node.global_position
	if _stage and is_instance_valid(_stage):
		anchor_local = _stage.to_local(anchor_node.global_position)
	var base_pos: Vector2 = anchor_local + Vector2(x_nudge, -(head_h + 62.0))

	if _arrow_bob_tween and _arrow_bob_tween.is_valid():
		_arrow_bob_tween.kill()

	var move_tw: Tween = create_tween()
	move_tw.tween_property(turn_indicator_arrow, "position", base_pos, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await move_tw.finished

	if not is_instance_valid(turn_indicator_arrow) or not turn_indicator_arrow.visible:
		return

	_arrow_bob_tween = create_tween().set_loops()
	_arrow_bob_tween.tween_property(turn_indicator_arrow, "position:y", base_pos.y - 10.0, 0.40).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_arrow_bob_tween.tween_property(turn_indicator_arrow, "position:y", base_pos.y + 4.0, 0.40).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _trigger_hit_stop() -> void:
	if _hit_stop_active or hit_stop_duration <= 0.0:
		return
	_hit_stop_active = true
	_hit_stop_start_msec = Time.get_ticks_msec()
	Engine.time_scale = 0.0
	# ignore_time_scale = true (3rd arg) + wall-clock _process watchdog (>120ms) guarantees Engine.time_scale never freezes!
	await get_tree().create_timer(hit_stop_duration, true, false, true).timeout
	Engine.time_scale = 1.0
	_hit_stop_active = false
	_hit_stop_start_msec = 0

func _play_cinematic_ultimate_intro(attacker: CharacterStats) -> void:
	if not combat_camera or not visual_controller or not attacker:
		return
	var atk_anim: CombatSpriteAnimator = visual_controller.get_animator_for(attacker)
	# CombatCamera is a world-space sibling of `_stage`, so its neutral home is the
	# live viewport centre and the focus point is the fighter's global position.
	var vp_center: Vector2 = _viewport_size * 0.5
	var focus_pos: Vector2 = vp_center
	if atk_anim and is_instance_valid(atk_anim):
		focus_pos = atk_anim.global_position

	var zoom_dur: float = 0.22 / maxf(1.0, _presentation_scale())
	var hold_dur: float = 0.50 / maxf(1.0, _presentation_scale())

	if special_attack_banner:
		special_attack_banner.text = "⚡ SPECIAL ATTACK! — %s ⚡" % attacker.character_name.to_upper()
		special_attack_banner.visible = true
		special_attack_banner.modulate.a = 0.0
		special_attack_banner.pivot_offset = special_attack_banner.size * 0.5
		special_attack_banner.scale = Vector2(0.75, 0.75)

	# Task 10: Tween Camera2D.zoom to Vector2(1.5, 1.5) targeting the attacker, pause 0.5s, then tween back to Vector2(1.0, 1.0)
	var in_tw: Tween = create_tween().set_parallel(true)
	if ultimate_dimmer:
		in_tw.tween_property(ultimate_dimmer, "color:a", 0.62, zoom_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	in_tw.tween_property(combat_camera, "position", focus_pos, zoom_dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	in_tw.tween_property(combat_camera, "zoom", Vector2(1.5, 1.5), zoom_dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if special_attack_banner:
		in_tw.tween_property(special_attack_banner, "modulate:a", 1.0, zoom_dur * 0.8)
		in_tw.tween_property(special_attack_banner, "scale", Vector2(1.06, 1.06), zoom_dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await in_tw.finished

	if special_attack_banner:
		var flash_tw: Tween = create_tween()
		flash_tw.tween_property(special_attack_banner, "modulate", Color(1.3, 1.3, 1.3, 1.0), hold_dur * 0.5)
		flash_tw.tween_property(special_attack_banner, "modulate", Color.WHITE, hold_dur * 0.5)
		await flash_tw.finished
	else:
		await get_tree().create_timer(hold_dur).timeout

	var out_tw: Tween = create_tween().set_parallel(true)
	if ultimate_dimmer:
		out_tw.tween_property(ultimate_dimmer, "color:a", 0.0, 0.16)
	out_tw.tween_property(combat_camera, "position", vp_center, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	out_tw.tween_property(combat_camera, "zoom", Vector2(1.0, 1.0), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if special_attack_banner:
		out_tw.tween_property(special_attack_banner, "modulate:a", 0.0, 0.14)
	await out_tw.finished

	if special_attack_banner:
		special_attack_banner.visible = false

func _update_active_hp_bar_pulse(delta: float) -> void:
	if not turn_manager or not turn_manager.combat_active:
		return
	_hp_pulse_time += delta * 6.5
	var active_actor: CharacterStats = turn_manager.get_current_actor()
	var pulse_val: float = 0.5 + 0.5 * sin(_hp_pulse_time)

	for fighter in floating_bars.keys():
		var c: CharacterStats = fighter as CharacterStats
		var ui: Dictionary = floating_bars[fighter]
		var hp_bar: TextureProgressBar = ui.get("hp_bar") as TextureProgressBar
		if not hp_bar or not is_instance_valid(hp_bar):
			continue
		var is_player: bool = bool(ui.get("is_player", true))
		var base_tint: Color = Color.WHITE if is_player else Color(1.0, 0.36, 0.36, 1.0)

		if c == active_actor and c.is_alive():
			hp_bar.tint_progress = base_tint.lerp(Color(1.25, 1.18, 0.55, 1.0), 0.42 * pulse_val)
		else:
			hp_bar.tint_progress = base_tint

func screen_shake(intensity: float, duration: float) -> void:
	if duration <= 0.0 or intensity <= 0.0:
		return
	if SettingsManager and not SettingsManager.screen_shake:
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
				"id": "mutant_006",
				"name": "Aethertech Artillery",
				"sheet_prefix": "AethertechArtillery",
				"family": "Mechatron",
				"attack_type": "Ranged",
				"tier": 1,
				"rarity": "Legendary",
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

		# 10% chance per enemy to spawn as a massive Colosseum Boss (3x HP & 3x ATK using its 4x2 HD Mutant Sheets!)
		if rng.randf() < 0.10:
			base_dict["is_boss"] = true
			base_dict["name"] = "[BOSS] %s" % str(base_dict.get("name", "Magma Golem"))
			base_dict["rarity"] = "Legendary"
			base_dict["hp"] = int(base_dict["hp"]) * 3
			base_dict["attack"] = int(base_dict["attack"]) * 3

		result.append(base_dict)

	return result

func _build_stats_from_mutant_dict(data: Dictionary) -> CharacterStats:
	var m_id: String = str(data.get("id", "mutant_085"))
	var m_name: String = str(data.get("name", "Magma Golem"))
	var m_prefix: String = str(data.get("sheet_prefix", ""))
	var m_family: String = str(data.get("family", "Pyroclast"))
	var m_atk_type: String = str(data.get("attack_type", ""))
	var m_tier: int = int(data.get("tier", 1))
	var m_level: int = int(data.get("level", 1))
	var m_rarity: String = str(data.get("rarity", "Epic"))
	var hp: int = int(data.get("hp", 200))
	var atk: int = int(data.get("attack", 30))
	var def_val: int = int(data.get("defense", 10))
	var spd: int = int(data.get("speed", 50))
	var m_trait: String = str(data.get("trait", "Stoic"))
	var elem_enum: CharacterStats.Element = _parse_element(str(data.get("element", "Neutral")))

	var st := CharacterStats.new(
		m_name, hp, atk, def_val, spd, elem_enum, m_id, m_family, m_trait, m_tier, m_level, m_rarity, m_atk_type, m_prefix
	)
	st.is_boss = bool(data.get("is_boss", false))
	return st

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

func _resolve_mutant_sheets(fighter: CharacterStats) -> Dictionary:
	return CombatVisualController.load_mutant_sheet_set(fighter)

# --- STAGGERED 3v3 FIGHTER FORMATIONS (Vanguard, Center, Flank on Arena Floor, z_index = 0) ---

func _setup_team_sprites(p_team: Array[CharacterStats], e_team: Array[CharacterStats]) -> void:
	player_animators.clear()
	enemy_animators.clear()
	_enemy_hitboxes.clear()
	floating_bars.clear()
	_portrait_cache.clear()
	_presentation_hp.clear()
	_pending_defeats.clear()
	_presentation_busy = false
	_match_over = false
	_result_shown = false

	var p_container: Node2D = _ensure_stage_child("PlayerTeamSprites")
	var e_container: Node2D = _ensure_stage_child("EnemyTeamSprites")
	for container in [p_container, e_container]:
		container.z_index = 0
		container.z_as_relative = false
		container.y_sort_enabled = true
		for child in container.get_children():
			child.free()

	# Staggered side-view formation. Front row feet at y=384, back row at y=456;
	# tighter than before so the back flank stays inside the 720 design height.
	var columns: Array[float] = [0.0, 1.0, 2.0]
	var rows: Array[float] = [0.0, 1.0, 2.0]
	# Feet sit this far above the design-space floor line so the back row never
	# walks below y=720 (the HUD bar) on a 16:9 screen.
	var front_y: float = 424.0
	var row_step: float = 34.0
	var column_step: float = 86.0
	var player_center_x: float = DESIGN_SIZE.x * 0.5 - 186.0
	var enemy_center_x: float = DESIGN_SIZE.x * 0.5 + 186.0
	var player_positions: Array[Vector2] = []
	var enemy_positions: Array[Vector2] = []
	for i in range(3):
		player_positions.append(Vector2(player_center_x - columns[i] * column_step, front_y + rows[i] * row_step))
		enemy_positions.append(Vector2(enemy_center_x + columns[i] * column_step, front_y + rows[i] * row_step))

	for i in range(3):
		# --- player slot: animator feet at (0,0), wrapped in FighterSlotRoot ---
		var p_slot_root := Node2D.new()
		p_slot_root.name = "FighterSlotRoot_Player%d" % (i + 1)
		p_slot_root.position = player_positions[i]
		p_container.add_child(p_slot_root)

		var p_anim := CombatSpriteAnimator.new()
		p_anim.name = "PlayerSprite%d" % (i + 1)
		p_anim.position = Vector2.ZERO
		p_slot_root.add_child(p_anim)

		var p_sheets: Dictionary = _resolve_mutant_sheets(p_team[i])
		p_anim.flip_h = false # Player faces right
		_configure_animator_sheets(p_anim, p_sheets)
		_apply_fighter_scale(p_anim, p_team[i])
		_attach_floating_fighter_bar(p_slot_root, p_team[i], true)
		_cache_fighter_portrait(p_team[i], p_anim)
		player_animators.append(p_anim)

		# --- enemy slot + clickable hitbox ---
		var e_slot_root := Node2D.new()
		e_slot_root.name = "FighterSlotRoot_Enemy%d" % (i + 1)
		e_slot_root.position = enemy_positions[i]
		e_container.add_child(e_slot_root)

		var e_anim := CombatSpriteAnimator.new()
		e_anim.name = "EnemySprite%d" % (i + 1)
		e_anim.position = Vector2.ZERO
		e_slot_root.add_child(e_anim)

		var e_sheets: Dictionary = _resolve_mutant_sheets(e_team[i])
		e_anim.flip_h = true # Enemy faces left
		_configure_animator_sheets(e_anim, e_sheets)
		_apply_fighter_scale(e_anim, e_team[i])
		_attach_floating_fighter_bar(e_slot_root, e_team[i], false)
		_attach_enemy_target_hitbox(e_slot_root, e_team[i])
		_cache_fighter_portrait(e_team[i], e_anim)
		enemy_animators.append(e_anim)

## Moves world-space nodes declared in the scene file under the responsive stage.
func _reparent_stage_nodes() -> void:
	if _stage == null:
		return
	var world_names: Array[String] = [
		"ArenaFloor", "RefereeSprite", "StadiumLightLeft", "StadiumLightRight",
		"ForegroundEnvironment", "ArenaParticles", "TurnIndicatorArrow",
		"TargetIndicatorArrow", "FloatingDamageLayer",
		"PlayerTeamSprites", "EnemyTeamSprites"
	]
	for node_name in world_names:
		var node: Node2D = get_node_or_null(node_name) as Node2D
		if node and node.get_parent() != _stage:
			node.reparent(_stage, true)
	# World sprites use negative z_index to sit behind the fighters. Parented under
	# the stage those indices would be relative to the stage itself, so make them
	# absolute (otherwise the arena floor can vanish behind fighters on some builds).
	for node_name in ["ArenaFloor", "RefereeSprite"]:
		var back_node: Node2D = get_node_or_null(node_name) as Node2D
		if back_node:
			back_node.z_as_relative = false
	for node_name in ["StadiumLightLeft", "StadiumLightRight", "ArenaParticles"]:
		var fx_node: Node2D = get_node_or_null(node_name) as Node2D
		if fx_node:
			fx_node.z_as_relative = false

func _ensure_stage_child(node_name: String) -> Node2D:
	var existing: Node2D = get_node_or_null(node_name) as Node2D
	if existing == null and _stage:
		existing = _stage.get_node_or_null(node_name) as Node2D
	if existing == null:
		existing = Node2D.new()
		existing.name = node_name
		(_stage if _stage else self).add_child(existing)
	elif _stage and existing.get_parent() != _stage:
		existing.reparent(_stage, true)
	return existing

## Fit the mutant to its own measured silhouette: tiers read as visibly bigger and
## wide attack poses are kept from overlapping the neighbouring slot.
func _apply_fighter_scale(anim: CombatSpriteAnimator, fighter: CharacterStats) -> void:
	if anim == null or fighter == null:
		return
	# 128-142px tall in a 720-unit design space; the bottom-left/centre HUD starts
	# at y=648, so even a boss (with its overhead card) clears it.
	var target_h: float = 138.0 if fighter.tier >= 2 else 124.0
	if fighter.is_boss:
		target_h *= 1.3
	var max_w: float = 214.0 if fighter.is_boss else 178.0
	var fit: float = anim.suggest_display_scale(target_h, max_w)
	anim.scale = Vector2(fit, fit)

func _cache_fighter_portrait(fighter: CharacterStats, anim: CombatSpriteAnimator) -> void:
	if fighter == null or anim == null:
		return
	var atlas: AtlasTexture = CombatVisualController._make_portrait(anim.idle_sheet)
	_portrait_cache[fighter] = atlas
	anim.set_meta("portrait", atlas)

func _attach_enemy_target_hitbox(slot_root: Node2D, enemy_fighter: CharacterStats) -> void:
	var hitbox := Control.new()
	hitbox.name = "TargetHitbox"
	var hb_h: float = _get_fighter_visual_height(enemy_fighter) + 34.0
	var hb_w: float = 168.0 if enemy_fighter.is_boss else 146.0
	hitbox.position = Vector2(-hb_w * 0.5, -hb_h + 12.0)
	hitbox.size = Vector2(hb_w, hb_h)
	# PASS (not STOP) so a stray tap on empty space still reaches the HUD.
	hitbox.mouse_filter = Control.MOUSE_FILTER_PASS
	hitbox.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# `accept_event()` needs the event object inside the closure; it is forwarded
	# to the viewport so the tap does not also land on whatever is behind it.
	hitbox.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			select_enemy_target(enemy_fighter)
			get_viewport().set_input_as_handled()
		elif event is InputEventScreenTouch and event.pressed:
			select_enemy_target(enemy_fighter)
			get_viewport().set_input_as_handled()
	)
	slot_root.add_child(hitbox)
	_enemy_hitboxes[enemy_fighter] = hitbox

func _configure_animator_sheets(anim: CombatSpriteAnimator, sheets: Dictionary) -> void:
	anim.centered = true
	anim.h_frames = 4
	anim.v_frames = 2
	anim.hframes = 4
	anim.vframes = 2
	anim.configure_mutant_sheets(
		sheets.get("idle") as Texture2D,
		sheets.get("attack") as Texture2D,
		sheets.get("hurt") as Texture2D,
		sheets.get("die") as Texture2D,
		sheets.get("flex") as Texture2D,
		str(sheets.get("prefix", ""))
	)
	anim.modulate = Color.WHITE
	anim.self_modulate = Color.WHITE
	anim.force_revive_for_new_match()


func _attach_floating_fighter_bar(slot_root: Node2D, fighter: CharacterStats, is_player: bool) -> void:
	var holder := Node2D.new()
	holder.name = "FloatingHPAnchor"
	holder.z_index = 14
	holder.z_as_relative = false
	# These are real Control nodes: the stage scale must not shrink the text.
	holder.scale = Vector2.ONE / maxf(0.05, _stage_scale)
	var head_h: float = _get_fighter_visual_height(fighter)
	holder.position = Vector2(0.0, -(head_h + 10.0))
	slot_root.add_child(holder)

	var bar_w: float = 122.0
	var card := PanelContainer.new()
	card.name = "FloatingBarPanel"
	card.position = Vector2(-bar_w * 0.5, -42.0)
	card.custom_minimum_size = Vector2(bar_w, 40.0)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var card_sb: StyleBox = UIManagerScript.create_panel_stylebox(6.0, 4.0)
	card.add_theme_stylebox_override("panel", card_sb)
	holder.add_child(card)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 2)
	card.add_child(vb)

	var top_row := HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_theme_constant_override("separation", 3)
	vb.add_child(top_row)

	var name_lbl := Label.new()
	name_lbl.text = fighter.character_name
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.clip_text = true
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_lbl.add_theme_font_size_override("font_size", 10)
	name_lbl.add_theme_color_override("font_color", Color.WHITE)
	name_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	name_lbl.add_theme_constant_override("shadow_offset_x", 1)
	name_lbl.add_theme_constant_override("shadow_offset_y", 1)
	top_row.add_child(name_lbl)

	var status_row := HBoxContainer.new()
	status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_row.add_theme_constant_override("separation", 2)
	top_row.add_child(status_row)

	var burn_badge: HBoxContainer = _create_status_badge(ICON_BURN_PATH, Color("ff7b47"))
	var freeze_badge: HBoxContainer = _create_status_badge(ICON_FREEZE_PATH, Color("7fe8ff"))
	var poison_badge: HBoxContainer = _create_status_badge(ICON_POISON_PATH, Color("7dff88"))
	status_row.add_child(burn_badge)
	status_row.add_child(freeze_badge)
	status_row.add_child(poison_badge)

	var hp_bar: TextureProgressBar = UIManagerScript.create_texture_progress_bar(
		UI_HP_BAR_BG_PATH,
		UI_HP_BAR_FILL_PATH,
		Vector2(0.0, 11.0),
		float(fighter.max_health),
		float(fighter.current_health)
	)
	if not is_player:
		hp_bar.tint_progress = Color(1.0, 0.36, 0.36, 1.0)
	vb.add_child(hp_bar)

	var hp_txt := Label.new()
	hp_txt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hp_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_txt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_txt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_txt.add_theme_font_size_override("font_size", 8)
	hp_txt.add_theme_color_override("font_color", Color.WHITE)
	hp_txt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	hp_txt.add_theme_constant_override("shadow_offset_x", 1)
	hp_txt.add_theme_constant_override("shadow_offset_y", 1)
	hp_bar.add_child(hp_txt)

	var mana_bar: TextureProgressBar = UIManagerScript.create_texture_progress_bar(
		UI_MANA_BAR_BG_PATH,
		UI_MANA_BAR_FILL_PATH,
		Vector2(0.0, 6.0),
		float(CharacterStats.MAX_MANA),
		float(fighter.current_mana)
	)
	vb.add_child(mana_bar)

	floating_bars[fighter] = {
		"anchor": holder,
		"panel": card,
		"stylebox": card_sb,
		"is_player": is_player,
		"name_lbl": name_lbl,
		"hp_bar": hp_bar,
		"hp_text": hp_txt,
		"mana_bar": mana_bar,
		"burn_badge": burn_badge,
		"freeze_badge": freeze_badge,
		"poison_badge": poison_badge
	}

# --- TOPMOST MGG-STYLE COMBAT UI (CanvasLayer layer = 20) ---

func _setup_combat_ui(_p_team: Array[CharacterStats], _e_team: Array[CharacterStats]) -> void:
	var ui_theme: Theme = UIManagerScript.create_mobile_theme()

	var ui_layer := CanvasLayer.new()
	ui_layer.name = "CombatUI"
	ui_layer.layer = 20
	add_child(ui_layer)

	# Every HUD element lives under a single scaled root so the whole overlay
	# adapts together (anchors + scale) instead of fighting fixed pixel offsets.
	_ui_root = Control.new()
	_ui_root.name = "CombatHudRoot"
	_ui_root.theme = ui_theme
	_ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(_ui_root)

	# 1. TOP LEFT: Clean Wooden Door Exit Button (Icon_Exit.png + Exit text, anchored top-left for mobile!)
	exit_button = Button.new()
	exit_button.name = "ExitDoorButton"
	exit_button.theme = ui_theme
	exit_button.text = " Exit"
	exit_button.icon = _load_combat_hud_icon(ICON_EXIT_PATH)
	exit_button.expand_icon = true
	exit_button.tooltip_text = "Leave Arena & Return to Sanctuary"
	exit_button.anchor_left = 0.0
	exit_button.anchor_right = 0.0
	exit_button.anchor_top = 0.0
	exit_button.anchor_bottom = 0.0
	exit_button.offset_left = 14.0
	exit_button.offset_top = 12.0
	exit_button.offset_right = 118.0
	exit_button.offset_bottom = 54.0
	exit_button.custom_minimum_size = Vector2(104.0, 42.0)
	UIManagerScript.style_small_chrome_button(exit_button)
	exit_button.pressed.connect(_on_retreat_pressed)
	_ui_root.add_child(exit_button)

	# 2. TOP CENTER: Turn Order Portrait Strip (exact turn_queue order, active unit highlighted!)
	var top_center_wrap := CenterContainer.new()
	top_center_wrap.name = "TurnOrderCenter"
	top_center_wrap.theme = ui_theme
	top_center_wrap.anchor_left = 0.0
	top_center_wrap.anchor_right = 1.0
	top_center_wrap.anchor_top = 0.0
	top_center_wrap.anchor_bottom = 0.0
	top_center_wrap.offset_top = 6.0
	# Holds the league banner *and* the portrait strip: 2x20 banner lines plus a
	# 48px active portrait slot, with the panel's own padding on top.
	top_center_wrap.offset_bottom = 108.0
	top_center_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(top_center_wrap)

	var queue_panel := PanelContainer.new()
	queue_panel.name = "TurnOrderPanel"
	queue_panel.add_theme_stylebox_override("panel", UIManagerScript.create_panel_stylebox(12.0, 4.0))
	top_center_wrap.add_child(queue_panel)

	# A PanelContainer lays all of its children in the same rect, so the banner and
	# the portrait strip need a single column between them or they would draw on
	# top of each other.
	var queue_col := VBoxContainer.new()
	queue_col.name = "TurnOrderColumn"
	queue_col.alignment = BoxContainer.ALIGNMENT_CENTER
	queue_col.add_theme_constant_override("separation", 2)
	queue_panel.add_child(queue_col)

	var queue_outer_hb := HBoxContainer.new()
	queue_outer_hb.name = "TurnOrderRow"
	queue_outer_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	queue_outer_hb.add_theme_constant_override("separation", 10)

	# League banner: the bold centred strip from the reference, with the round line
	# directly beneath it.
	var banner_col := VBoxContainer.new()
	banner_col.name = "LeagueBanner"
	banner_col.alignment = BoxContainer.ALIGNMENT_CENTER
	banner_col.add_theme_constant_override("separation", 0)
	queue_col.add_child(banner_col)

	league_banner_label = Label.new()
	league_banner_label.name = "LeagueBannerLabel"
	league_banner_label.text = "ARENA LEAGUE"
	league_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	league_banner_label.add_theme_font_size_override("font_size", 14)
	league_banner_label.add_theme_color_override("font_color", Color("ffd86b"))
	league_banner_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	league_banner_label.add_theme_constant_override("shadow_offset_x", 1)
	league_banner_label.add_theme_constant_override("shadow_offset_y", 2)
	banner_col.add_child(league_banner_label)

	round_badge_label = Label.new()
	round_badge_label.name = "RoundBadgeLabel"
	round_badge_label.text = "ROUND 1/3"
	round_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	round_badge_label.add_theme_font_size_override("font_size", 10)
	round_badge_label.add_theme_color_override("font_color", Color("93C5FD"))
	banner_col.add_child(round_badge_label)

	queue_col.add_child(queue_outer_hb)

	turn_order_hbox = HBoxContainer.new()
	turn_order_hbox.name = "TurnOrderGrid"
	turn_order_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	turn_order_hbox.add_theme_constant_override("separation", 6)
	queue_outer_hb.add_child(turn_order_hbox)

	# 3. BOTTOM LEFT: Responsive Speed (Icon_Speed.png) & Auto-Battle (Icon_Auto.png) Toggle Buttons
	var util_row := HBoxContainer.new()
	util_row.name = "BottomLeftUtils"
	util_row.theme = ui_theme
	util_row.anchor_left = 0.0
	util_row.anchor_right = 0.0
	util_row.anchor_top = 1.0
	util_row.anchor_bottom = 1.0
	util_row.offset_left = 14.0
	util_row.offset_right = 248.0
	util_row.offset_top = -54.0
	util_row.offset_bottom = -12.0
	util_row.add_theme_constant_override("separation", 8)
	_ui_root.add_child(util_row)

	speed_button = Button.new()
	speed_button.text = " 1x"
	speed_button.icon = _load_combat_hud_icon(ICON_SPEED_PATH)
	speed_button.expand_icon = true
	speed_button.clip_text = true
	speed_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speed_button.custom_minimum_size = Vector2(108.0, 42.0)
	speed_button.add_theme_font_size_override("font_size", 13)
	UIManagerScript.style_small_chrome_button(speed_button)
	speed_button.pressed.connect(_on_speed_toggle_pressed)
	util_row.add_child(speed_button)

	auto_button = Button.new()
	auto_button.text = " Auto: OFF"
	auto_button.icon = _load_combat_hud_icon(ICON_AUTO_PATH)
	auto_button.expand_icon = true
	auto_button.clip_text = true
	auto_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	auto_button.custom_minimum_size = Vector2(118.0, 42.0)
	auto_button.add_theme_font_size_override("font_size", 13)
	UIManagerScript.style_small_chrome_button(auto_button)
	auto_button.pressed.connect(_on_auto_toggle_pressed)
	util_row.add_child(auto_button)

	# 4. BOTTOM CENTER: Large, Clean Mobile Action Buttons (Icon_Strike.png & Icon_Special.png)
	var action_center := CenterContainer.new()
	action_center.name = "BottomCenterActions"
	action_center.theme = ui_theme
	action_center.anchor_left = 0.0
	action_center.anchor_right = 1.0
	action_center.anchor_top = 1.0
	action_center.anchor_bottom = 1.0
	action_center.offset_top = -72.0
	action_center.offset_bottom = -10.0
	action_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(action_center)

	var strike_row := HBoxContainer.new()
	strike_row.alignment = BoxContainer.ALIGNMENT_CENTER
	strike_row.add_theme_constant_override("separation", 12)
	action_center.add_child(strike_row)

	attack_button = Button.new()
	attack_button.text = "⚔ STRIKE (+25 Mana)"
	attack_button.icon = _load_combat_hud_icon(ICON_STRIKE_PATH)
	attack_button.expand_icon = true
	attack_button.clip_text = true
	attack_button.custom_minimum_size = Vector2(226.0, 54.0)
	attack_button.add_theme_font_size_override("font_size", 15)
	attack_button.pressed.connect(_on_attack_button_pressed)
	_style_action_button(attack_button, UIManagerScript.UI_BTN_STRIKE_PATH)
	strike_row.add_child(attack_button)

	# Signature taunt. Costs no mana and cannot lose the match: it is a flourish
	# shown during the player's own turn.
	flex_button = Button.new()
	flex_button.name = "FlexButton"
	flex_button.text = "FLEX"
	flex_button.clip_text = true
	flex_button.custom_minimum_size = Vector2(104.0, 54.0)
	flex_button.add_theme_font_size_override("font_size", 15)
	flex_button.tooltip_text = "Your champion shows off its signature pose"
	flex_button.pressed.connect(_on_flex_pressed)
	strike_row.add_child(flex_button)

	special_button = Button.new()
	special_button.text = "SPECIAL (100 Mana)"
	special_button.icon = _load_combat_hud_icon(ICON_SPECIAL_PATH)
	special_button.expand_icon = true
	special_button.clip_text = true
	special_button.custom_minimum_size = Vector2(226.0, 54.0)
	special_button.add_theme_font_size_override("font_size", 15)
	special_button.disabled = true
	special_button.pressed.connect(_on_special_button_pressed)
	_style_special_button(special_button)
	strike_row.add_child(special_button)

	# 5. BOTTOM RIGHT: explicit RETREAT button (the top-left icon stays as the
	# quick exit; the reference puts a labelled retreat next to the action row).
	var retreat_row := HBoxContainer.new()
	retreat_row.name = "BottomRightRetreat"
	retreat_row.theme = ui_theme
	retreat_row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	retreat_row.offset_left = -150.0
	retreat_row.offset_right = -12.0
	retreat_row.offset_top = -62.0
	retreat_row.offset_bottom = -12.0
	retreat_row.alignment = BoxContainer.ALIGNMENT_END
	_ui_root.add_child(retreat_row)

	var retreat_button := Button.new()
	retreat_button.name = "RetreatButton"
	retreat_button.text = "RETREAT"
	retreat_button.tooltip_text = "Forfeit the match and return to your sanctuary"
	retreat_button.custom_minimum_size = Vector2(132.0, 46.0)
	retreat_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	retreat_button.add_theme_font_size_override("font_size", 14)
	UIManagerScript.style_small_chrome_button(retreat_button)
	retreat_button.pressed.connect(_on_retreat_pressed)
	retreat_row.add_child(retreat_button)

	_build_fighter_side_cards(_p_team, _e_team)

	_build_end_modal(_ui_root, ui_theme)
	_apply_responsive_layout()
	_apply_end_modal_layout()

# --- SIDE FIGHTER CARDS -------------------------------------------------------
# Fixed left (player) and right (enemy) columns of portrait cards, matching the
# reference. They complement the small floating bars above each fighter: the
# floating bars stay for in-world readability, the side cards give the full
# name / level / HP / mana / stat readout without covering the arena.
var _side_card_panels: Array = []      # [{fighter, panel, hp_bar, hp_text, mana_bar}]

func _build_fighter_side_cards(p_team: Array[CharacterStats], e_team: Array[CharacterStats]) -> void:
	_side_card_panels.clear()

	var player_col := _make_side_column("PlayerCards", Control.PRESET_TOP_LEFT)
	var enemy_col := _make_side_column("EnemyCards", Control.PRESET_TOP_RIGHT)

	for i in range(p_team.size()):
		_side_card_panels.append(_make_fighter_card(p_team[i], true, player_col))
	for i in range(e_team.size()):
		_side_card_panels.append(_make_fighter_card(e_team[i], false, enemy_col))

func _make_side_column(col_name: String, preset: int) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.name = col_name
	col.set_anchors_and_offsets_preset(preset)
	col.add_theme_constant_override("separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var is_left: bool = preset == Control.PRESET_TOP_LEFT
	var x: float = 10.0
	if is_left:
		col.offset_left = x
		col.offset_right = x + SIDE_CARD_W
	else:
		col.offset_left = -SIDE_CARD_W - x
		col.offset_right = -x
	col.offset_top = 150.0
	_ui_root.add_child(col)
	return col

const SIDE_CARD_W: float = 196.0
const SIDE_CARD_H: float = 84.0

func _make_fighter_card(fighter: CharacterStats, is_player: bool, parent: VBoxContainer) -> Dictionary:
	var card := PanelContainer.new()
	card.name = "Card_" + fighter.character_name
	card.custom_minimum_size = Vector2(SIDE_CARD_W, SIDE_CARD_H)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var panel_sb: StyleBox = UIManagerScript.create_side_panel_stylebox()
	card.add_theme_stylebox_override("panel", panel_sb)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)

	# Portrait, framed in the generated gold square.
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(52, 52)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame_sb: StyleBox = UIManagerScript.create_portrait_frame_stylebox()
	if frame_sb != null:
		frame.add_theme_stylebox_override("panel", frame_sb)
	row.add_child(frame)

	var portrait := TextureRect.new()
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.flip_h = not is_player
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _black_key_material:
		portrait.material = _black_key_material
	portrait.texture = _portrait_cache.get(fighter, null) as Texture2D
	frame.add_child(portrait)

	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 1)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(stack)

	var name_lbl := Label.new()
	name_lbl.text = fighter.character_name
	name_lbl.clip_text = true
	name_lbl.add_theme_font_size_override("font_size", 11)
	name_lbl.add_theme_color_override("font_color", Color("eef3fb"))
	stack.add_child(name_lbl)

	var lvl_lbl := Label.new()
	lvl_lbl.text = "Lv.%d" % maxi(1, fighter.mutant_level)
	lvl_lbl.add_theme_font_size_override("font_size", 9)
	lvl_lbl.add_theme_color_override("font_color", Color("9fb4d4"))
	stack.add_child(lvl_lbl)

	# HP bar: green for allies, red for enemies, using the canonical bar factory so
	# the underlay + nine-patch stretch match every other bar in the game.
	var hp_bar: TextureProgressBar = UIManagerScript.create_texture_progress_bar(
		UI_HP_BAR_BG_PATH,
		UI_HP_BAR_FILL_PATH,
		Vector2(0.0, 12.0),
		float(fighter.max_health),
		float(fighter.current_health)
	)
	# The fill art is already green, so an enemy tint has to be a *multiply* that
	# shifts green -> red. A plain red tint would crush it to near-black.
	if not is_player:
		hp_bar.tint_progress = Color(1.0, 0.36, 0.36, 1.0)
	stack.add_child(hp_bar)

	var hp_txt := Label.new()
	hp_txt.text = "%d/%d" % [fighter.current_health, fighter.max_health]
	hp_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_txt.add_theme_font_size_override("font_size", 8)
	hp_txt.add_theme_color_override("font_color", Color.WHITE)
	hp_txt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bar.add_child(hp_txt)

	var mana_bar: TextureProgressBar = UIManagerScript.create_texture_progress_bar(
		UI_MANA_BAR_BG_PATH,
		UI_MANA_BAR_FILL_PATH,
		Vector2(0.0, 6.0),
		float(CharacterStats.MAX_MANA),
		float(fighter.current_mana)
	)
	stack.add_child(mana_bar)

	var stat_lbl := Label.new()
	stat_lbl.text = "SPD %d   ATK %d" % [fighter.speed, fighter.attack]
	stat_lbl.add_theme_font_size_override("font_size", 8)
	stat_lbl.add_theme_color_override("font_color", Color("b8c4d8"))
	stat_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(stat_lbl)

	parent.add_child(card)
	return {
		"fighter": fighter,
		"panel": card,
		"hp_bar": hp_bar,
		"hp_text": hp_txt,
		"mana_bar": mana_bar,
	}

## Pushes live values into the side cards. Called from _refresh_all_fighter_cards.
func _refresh_side_cards() -> void:
	for entry in _side_card_panels:
		var c: CharacterStats = entry.get("fighter") as CharacterStats
		if c == null:
			continue
		var panel: PanelContainer = entry.get("panel") as PanelContainer
		if panel == null or not is_instance_valid(panel):
			continue
		if not c.is_alive() and not _pending_defeats.has(c):
			panel.visible = false
			continue
		panel.visible = true
		var shown_hp: int = c.current_health
		if _presentation_busy and _presentation_hp.has(c):
			shown_hp = clampi(int(_presentation_hp[c]), 0, c.max_health)
		var hp_bar: TextureProgressBar = entry.get("hp_bar") as TextureProgressBar
		var hp_txt: Label = entry.get("hp_text") as Label
		var mana_bar: TextureProgressBar = entry.get("mana_bar") as TextureProgressBar
		if hp_bar:
			hp_bar.max_value = float(c.max_health)
			hp_bar.value = float(shown_hp)
		if hp_txt:
			hp_txt.text = "%d/%d" % [shown_hp, c.max_health]
		if mana_bar:
			mana_bar.value = float(c.current_mana)

func _load_combat_hud_icon(icon_path: String) -> Texture2D:
	if ResourceLoader.exists(icon_path):
		return load(icon_path) as Texture2D
	return null

func _refresh_turn_order_bar() -> void:
	if not turn_order_hbox or not turn_manager:
		return

	if round_badge_label:
		round_badge_label.text = "ROUND %d/3" % clampi(turn_manager.current_round, 1, 3)

	for child in turn_order_hbox.get_children():
		child.queue_free()

	# Build exact remaining queue order: current actor at index 0 followed by upcoming living units in turn_queue!
	var display_order: Array[CharacterStats] = []
	for u in turn_manager.turn_queue:
		if u and u.is_alive():
			display_order.append(u)

	# If queue hasn't populated yet, show speed-sorted living combatants
	if display_order.is_empty():
		for p in turn_manager.player_team:
			if p and p.is_alive():
				display_order.append(p)
		for e in turn_manager.enemy_team:
			if e and e.is_alive():
				display_order.append(e)
		display_order.sort_custom(func(a: CharacterStats, b: CharacterStats) -> bool:
			return a.speed > b.speed
		)

	var active_actor: CharacterStats = display_order[0] if not display_order.is_empty() else null

	for idx in range(display_order.size()):
		var unit: CharacterStats = display_order[idx]
		var is_active: bool = (unit == active_actor and idx == 0)
		var is_ally: bool = turn_manager.is_player_combatant(unit)

		var slot := PanelContainer.new()
		var icon_sz: float = 48.0 if is_active else 38.0
		slot.custom_minimum_size = Vector2(icon_sz, icon_sz)
		slot.tooltip_text = "%s (%s | SPD %d | HP %d/%d)" % [
			unit.character_name,
			"Ally" if is_ally else "Enemy",
			unit.speed,
			unit.current_health,
			unit.max_health
		]

		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("1E293B") if is_active else Color("0F172A")
		if is_active:
			sb.border_color = Color("FFD86B")
			sb.set_border_width_all(3)
		elif not is_ally and _has_manual_target_click and unit == current_target:
			sb.border_color = Color("EF4444")
			sb.set_border_width_all(2)
		else:
			sb.border_color = Color("3B82F6") if is_ally else Color("F87171")
			sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		sb.content_margin_left = 2.0
		sb.content_margin_right = 2.0
		sb.content_margin_top = 2.0
		sb.content_margin_bottom = 2.0
		slot.add_theme_stylebox_override("panel", sb)

		if not is_ally:
			slot.mouse_filter = Control.MOUSE_FILTER_STOP
			slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			var captured_enemy: CharacterStats = unit
			slot.gui_input.connect(func(ev: InputEvent) -> void:
				if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
					select_enemy_target(captured_enemy)
					slot.accept_event()
			)

		var portrait := TextureRect.new()
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		portrait.flip_h = not is_ally
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _black_key_material:
			portrait.material = _black_key_material
		portrait.texture = _portrait_cache.get(unit, null) as Texture2D
		slot.add_child(portrait)

		turn_order_hbox.add_child(slot)

## Skins an action button with one of the generated 9-slice plates, keeping the
## flat look as a fallback. `tint` darkens the disabled state.
func _style_action_button(btn: Button, path: String) -> void:
	var normal: StyleBox = UIManagerScript.create_action_button_stylebox(path)
	if normal == null:
		return
	var hover_tex: StyleBox = UIManagerScript.create_action_button_stylebox(path, Color(1.12, 1.10, 1.0, 1.0))
	var press_tex: StyleBox = UIManagerScript.create_action_button_stylebox(path, Color(0.82, 0.80, 0.78, 1.0))
	var disabled_tex: StyleBox = UIManagerScript.create_action_button_stylebox(path, Color(0.46, 0.46, 0.52, 1.0))
	for pair in [["normal", normal], ["hover", hover_tex], ["focus", hover_tex],
			["pressed", press_tex], ["disabled", disabled_tex]]:
		var sb: StyleBox = pair[1]
		if sb != null:
			btn.add_theme_stylebox_override(pair[0], sb)
	btn.add_theme_color_override("font_color", Color("fff6e0"))
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", Color(0.72, 0.74, 0.80, 0.9))

func _style_special_button(btn: Button) -> void:
	var special_sb: StyleBox = UIManagerScript.create_action_button_stylebox(UIManagerScript.UI_BTN_SPECIAL_PATH)
	if special_sb != null:
		_style_action_button(btn, UIManagerScript.UI_BTN_SPECIAL_PATH)
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("1E1B4B")
	sb.border_color = Color("3B82F6")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	var sb_hover := sb.duplicate() as StyleBoxFlat
	sb_hover.bg_color = Color("3B82F6")
	sb_hover.border_color = Color("93C5FD")
	var sb_disabled := sb.duplicate() as StyleBoxFlat
	sb_disabled.bg_color = Color(0.0588, 0.0902, 0.1647, 0.85)
	sb_disabled.border_color = Color("334155")
	sb_disabled.set_border_width_all(1)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb_hover)
	btn.add_theme_stylebox_override("focus", sb_hover)
	btn.add_theme_stylebox_override("disabled", sb_disabled)

func _build_end_modal(ui_parent: Control, ui_theme: Theme) -> void:
	end_modal = PanelContainer.new()
	end_modal.theme = ui_theme
	end_modal.visible = false
	ui_parent.add_child(end_modal)
	_apply_end_modal_layout()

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

func _create_status_badge(icon_path: String, tint_col: Color) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.visible = false
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 1)

	var icon_rect := TextureRect.new()
	icon_rect.custom_minimum_size = Vector2(11, 11)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _black_key_material:
		icon_rect.material = _black_key_material
	if ResourceLoader.exists(icon_path):
		icon_rect.texture = load(icon_path) as Texture2D
	hb.add_child(icon_rect)

	var turns_lbl := Label.new()
	turns_lbl.name = "TurnsLabel"
	turns_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	turns_lbl.add_theme_font_size_override("font_size", 8)
	turns_lbl.add_theme_color_override("font_color", tint_col)
	hb.add_child(turns_lbl)
	return hb

func _update_status_badge(badge: HBoxContainer, turns: int, _short_name: String) -> void:
	if not badge:
		return
	badge.visible = turns > 0
	if turns > 0:
		var lbl: Label = badge.get_node_or_null("TurnsLabel") as Label
		if lbl:
			lbl.text = str(turns)

func _refresh_all_fighter_cards() -> void:
	var active_actor: CharacterStats = turn_manager.get_current_actor() if turn_manager else null

	for fighter in floating_bars.keys():
		var c: CharacterStats = fighter as CharacterStats
		var ui: Dictionary = floating_bars[fighter]
		var panel: PanelContainer = ui.get("panel") as PanelContainer
		var sb: StyleBox = ui.get("stylebox") as StyleBox
		var hp_bar: TextureProgressBar = ui.get("hp_bar") as TextureProgressBar
		var hp_txt: Label = ui.get("hp_text") as Label
		var mana_bar: TextureProgressBar = ui.get("mana_bar") as TextureProgressBar
		var is_player: bool = bool(ui.get("is_player", true))
		if not panel or not is_instance_valid(panel):
			continue

		if not c.is_alive():
			# Keep the card visible (at 0 HP) while the killing blow is still being
			# presented; it disappears together with the death pose.
			if not _pending_defeats.has(c):
				panel.visible = false
				continue

		var shown_hp: int = c.current_health
		if _presentation_busy and _presentation_hp.has(c):
			shown_hp = clampi(int(_presentation_hp[c]), 0, c.max_health)
		else:
			_presentation_hp[c] = c.current_health

		panel.visible = true
		hp_bar.max_value = float(c.max_health)
		hp_bar.value = float(shown_hp)
		hp_txt.text = "%d/%d" % [shown_hp, c.max_health]
		mana_bar.value = float(c.current_mana)

		_update_status_badge(ui.get("burn_badge") as HBoxContainer, c.burn_turns, "B")
		_update_status_badge(ui.get("freeze_badge") as HBoxContainer, c.freeze_turns, "F")
		_update_status_badge(ui.get("poison_badge") as HBoxContainer, c.poison_turns, "P")

		if sb is StyleBoxTexture:
			var sbt := sb as StyleBoxTexture
			if c == active_actor:
				sbt.modulate_color = Color(1.22, 1.16, 0.92, 1.0)
			elif not is_player and _has_manual_target_click and c == current_target:
				sbt.modulate_color = Color(1.28, 0.82, 0.82, 1.0)
			else:
				sbt.modulate_color = Color.WHITE

	_refresh_side_cards()
	_refresh_turn_order_bar()
	_update_action_buttons()

## Disables the action row while a beat is playing (never leaves it stuck: the
## regular refresh re-enables whatever the rules allow).
func _set_combat_buttons_enabled(enabled: bool) -> void:
	if attack_button:
		attack_button.disabled = not enabled
	if special_button and not enabled:
		special_button.disabled = true
	if flex_button and not enabled:
		flex_button.disabled = true

func _update_action_buttons() -> void:
	if not turn_manager or not turn_manager.combat_active:
		_set_combat_buttons_enabled(false)
		if special_button:
			special_button.disabled = true
		if flex_button:
			flex_button.disabled = true
		return

	var actor: CharacterStats = turn_manager.get_current_actor()
	if not actor or _is_animating_turn or _presentation_busy or _match_over:
		_set_combat_buttons_enabled(false)
		if special_button:
			special_button.disabled = true
		if flex_button:
			flex_button.disabled = true
		return

	var actor_is_player: bool = turn_manager.is_player_combatant(actor)
	if not actor_is_player:
		# Enemies act automatically — never show an "Enemy Turn" button!
		attack_button.disabled = true
		attack_button.text = "⚔ STRIKE (+25 Mana)"
		special_button.disabled = true
		special_button.text = "SPECIAL (100 Mana)"
		if flex_button:
			flex_button.disabled = true
		return

	attack_button.disabled = is_auto_battle
	if flex_button:
		# The FLEX button only appears for champions that actually have a Flex
		# sheet, so it never looks broken on the others.
		flex_button.visible = visual_controller != null and visual_controller.has_flex(actor)
		flex_button.disabled = is_auto_battle or not flex_button.visible
	attack_button.text = "⚔ STRIKE (+25 Mana)"

	if actor.can_use_special() and not is_auto_battle:
		special_button.disabled = false
		special_button.text = "SPECIAL (2.5x!)"
	else:
		special_button.disabled = true
		special_button.text = "SPECIAL (%d/100)" % actor.current_mana

# --- SPEED, AUTO-BATTLE, AUTOMATIC ENEMY TURNS & COMBAT EXECUTION ---

func _get_step_delay() -> float:
	return 0.48 / _presentation_scale()

## One multiplier drives every presentation timing: sprite fps, step delays,
## damage-number drift and camera moves. `is_double_speed` is the in-combat
## toggle; the player's Battle Speed setting is the baseline underneath it.
func _presentation_scale() -> float:
	var base: float = SettingsManager.combat_speed if SettingsManager else 1.0
	return base * (2.0 if is_double_speed else 1.0)

func _on_speed_toggle_pressed() -> void:
	is_double_speed = not is_double_speed
	speed_button.text = " 2x" if is_double_speed else " 1x"
	if visual_controller:
		visual_controller.set_combat_speed_scale(_presentation_scale())
	if referee_sprite:
		referee_sprite.fps = 8.0 * _presentation_scale()

## The Auto-Battle setting seeds the in-combat toggle; the button still wins
## once the player touches it, so a mid-fight change is never fought over.
func _apply_auto_battle_setting() -> void:
	if SettingsManager and SettingsManager.auto_battle and not is_auto_battle:
		is_auto_battle = true
		if auto_button:
			auto_button.text = " Auto: ON"
		_update_action_buttons()
		if turn_manager and turn_manager.combat_active and not _is_animating_turn:
			_schedule_next_automated_turn()

func _on_auto_toggle_pressed() -> void:
	is_auto_battle = not is_auto_battle
	auto_button.text = " Auto: ON" if is_auto_battle else " Auto: OFF"
	_update_action_buttons()
	if is_auto_battle and turn_manager and turn_manager.combat_active and not _is_animating_turn:
		_schedule_next_automated_turn()

func _schedule_next_automated_turn() -> void:
	if not turn_manager or not turn_manager.combat_active or _is_animating_turn:
		return
	if _match_over or _presentation_busy:
		return
	var actor: CharacterStats = turn_manager.get_current_actor()
	if not actor or not actor.is_alive():
		return
	var actor_is_player: bool = turn_manager.is_player_combatant(actor)
	# Enemies ALWAYS act automatically; Player acts automatically only when Auto-Battle is ON!
	if (not actor_is_player) or is_auto_battle:
		var wait_sec: float = 0.16 if is_double_speed else 0.30
		await get_tree().create_timer(wait_sec).timeout
		if not is_inside_tree() or not turn_manager or not turn_manager.combat_active or _is_animating_turn or _presentation_busy or _match_over:
			return
		var cur_actor: CharacterStats = turn_manager.get_current_actor()
		if not cur_actor:
			return
		var cur_is_player: bool = turn_manager.is_player_combatant(cur_actor)
		if (not cur_is_player) or is_auto_battle:
			_execute_combat_step(cur_actor.can_use_special())

func _on_flex_pressed() -> void:
	if _presentation_busy or _match_over or not turn_manager:
		return
	var fighter: CharacterStats = turn_manager.get_current_actor()
	if fighter == null or not fighter.is_alive():
		return
	if not turn_manager.is_player_combatant(fighter):
		return
	if not visual_controller or not visual_controller.has_flex(fighter):
		return
	AudioManager.play_button_click()
	_presentation_busy = true
	_set_combat_buttons_enabled(false)
	await visual_controller.play_flex(fighter)
	_presentation_busy = false
	if not _match_over:
		_set_combat_buttons_enabled(true)

func _on_attack_button_pressed() -> void:
	var actor: CharacterStats = turn_manager.get_current_actor() if turn_manager else null
	if not actor or not turn_manager.is_player_combatant(actor):
		return
	_execute_combat_step(false)

func _on_special_button_pressed() -> void:
	var actor: CharacterStats = turn_manager.get_current_actor() if turn_manager else null
	if not actor or not turn_manager.is_player_combatant(actor):
		return
	_execute_combat_step(true)

func _execute_combat_step(use_special: bool) -> void:
	if not turn_manager or not turn_manager.combat_active or _is_animating_turn:
		return
	if _match_over or _presentation_busy:
		return
	_is_animating_turn = true
	_update_action_buttons()

	var actor: CharacterStats = turn_manager.get_current_actor()
	if actor and actor.can_use_special():
		var actor_is_player: bool = turn_manager.is_player_combatant(actor)
		var will_special: bool = use_special or (not actor_is_player)
		if will_special:
			if referee_sprite:
				referee_sprite.set_referee_state(RefereeAnimator.RefereeState.SHOUTING)
			await _play_cinematic_ultimate_intro(actor)

	if turn_manager and turn_manager.combat_active:
		_ensure_valid_current_target()
		turn_manager.execute_turn(use_special, current_target)
	else:
		_is_animating_turn = false
		_update_action_buttons()

func _on_round_started(_round_number: int, _turn_order: Array[CharacterStats]) -> void:
	_refresh_turn_order_bar()

func _on_turn_ready(active_combatant: CharacterStats, is_player_team: bool) -> void:
	if is_player_team:
		_ensure_valid_current_target()
	_refresh_target_indicator_arrow()
	_move_turn_arrow_to_actor(active_combatant, is_player_team)
	_refresh_all_fighter_cards()

	# If it's an Enemy's turn (or Auto-Battle is active) and nothing is currently
	# being presented, schedule execution.
	if not _match_over and not _presentation_busy and not _is_animating_turn and ((not is_player_team) or is_auto_battle):
		_schedule_next_automated_turn.call_deferred()

func _on_turn_ended_without_attack(_actor: CharacterStats, _reason: String) -> void:
	Engine.time_scale = 1.0
	_hit_stop_active = false
	_hit_stop_start_msec = 0
	_is_animating_turn = false
	_ensure_valid_current_target()
	_refresh_target_indicator_arrow()
	_refresh_all_fighter_cards()
	_update_action_buttons()

	if turn_manager and turn_manager.combat_active:
		_schedule_next_automated_turn()

func _on_attack_performed(
	attacker: CharacterStats,
	defender: CharacterStats,
	damage: int,
	elemental_mult: float,
	was_special: bool
) -> void:
	var involves_legendary: bool = (
		attacker.rarity.to_lower() == "legendary"
		or defender.rarity.to_lower() == "legendary"
	)

	_presentation_busy = true

	# Fires on the drawn contact frame of the attack sheet (see CombatVisualController).
	var impact_fx := func() -> void:
		# Commit the real HP for this target now that the blow has landed.
		if defender:
			_presentation_hp[defender] = defender.current_health
		if involves_legendary or was_special:
			screen_shake(legendary_shake_intensity, legendary_shake_duration)
		else:
			screen_shake(light_shake_intensity, light_shake_duration)
		_trigger_damage_flash(involves_legendary or was_special)
		_refresh_all_fighter_cards()
		_refresh_target_indicator_arrow()
		_spawn_impact_sparks(defender)
		await _trigger_hit_stop()

	if visual_controller:
		await visual_controller.play_attack_sequence(attacker, defender, damage, elemental_mult, was_special, impact_fx)
	else:
		await impact_fx.call()

	await get_tree().create_timer(_get_step_delay()).timeout

	# Defeat poses are *revealed* only now, so a unit can never collapse during the
	# wind-up or before the killing blow has visibly landed.
	_flush_pending_defeats()

	if visual_controller and turn_manager and turn_manager.combat_active:
		visual_controller.reset_living_to_idle()

	Engine.time_scale = 1.0
	_hit_stop_active = false
	_presentation_busy = false
	_is_animating_turn = false
	_ensure_valid_current_target()
	_refresh_target_indicator_arrow()
	_refresh_all_fighter_cards()
	_update_action_buttons()

	# Combat is already decided; this only controls when the result screen appears.
	if _match_over:
		_show_combat_result()
		return

	if turn_manager and turn_manager.combat_active:
		_schedule_next_automated_turn()

## Queues a defeat pose to be shown after the current choreography finishes.
func _queue_defeat_presentation(combatant: CharacterStats) -> void:
	if combatant == null:
		return
	if not _pending_defeats.has(combatant):
		_pending_defeats.append(combatant)
	if not _presentation_busy:
		_flush_pending_defeats()

func _flush_pending_defeats() -> void:
	if _pending_defeats.is_empty():
		return
	if visual_controller:
		for combatant in _pending_defeats:
			if is_instance_valid(combatant):
				visual_controller.present_defeat(combatant)
	_pending_defeats.clear()
	_refresh_all_fighter_cards()

## Small, art-free impact feedback so hits read as contact instead of a number pop.
func _spawn_impact_sparks(defender: CharacterStats) -> void:
	if visual_controller == null or defender == null:
		return
	var anim: CombatSpriteAnimator = visual_controller.get_animator_for(defender)
	if anim == null or not is_instance_valid(anim):
		return
	visual_controller._spawn_impact_burst(
		anim.global_position + Vector2(0.0, -58.0),
		_get_element_color(defender.element),
		false
	)

func _on_status_effect_triggered(combatant: CharacterStats, status_name: String, damage: int, skipped_turn: bool) -> void:
	if visual_controller and combatant:
		var anim: CombatSpriteAnimator = visual_controller.get_animator_for(combatant)
		if anim and is_instance_valid(anim):
			if skipped_turn:
				_spawn_status_callout(anim.global_position + Vector2(0.0, -70.0), "FROZEN!", Color("7FE8FF"))
			elif damage > 0:
				var scol: Color = Color("FF7B47") if status_name == "Burn" else Color("7DFF88")
				_spawn_status_callout(anim.global_position + Vector2(0.0, -70.0), "%s -%d" % [status_name.to_upper(), damage], scol)
	_refresh_all_fighter_cards()

func _spawn_status_callout(world_pos: Vector2, text_msg: String, col: Color) -> void:
	if not visual_controller:
		return
	visual_controller._ensure_fx_layer()
	if not visual_controller._fx_layer or not is_instance_valid(visual_controller._fx_layer):
		return
	var lbl := Label.new()
	lbl.text = text_msg
	lbl.position = world_pos + Vector2(-46.0, -24.0)
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	visual_controller._fx_layer.add_child(lbl)
	var dur: float = 0.75 / _presentation_scale()
	var tw: Tween = lbl.create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 42.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, dur).set_delay(dur * 0.25)
	tw.chain().tween_callback(lbl.queue_free)

func _on_combatant_defeated(combatant: CharacterStats, was_player_team: bool) -> void:
	# Target bookkeeping is safe immediately (the rules already decided), but the
	# death pose itself is deferred until the current choreography has landed.
	_queue_defeat_presentation(combatant)
	if not was_player_team:
		var hb: Control = _enemy_hitboxes.get(combatant, null) as Control
		if hb and is_instance_valid(hb):
			hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb.mouse_default_cursor_shape = Control.CURSOR_ARROW
		if combatant == current_target:
			_has_manual_target_click = false
			if target_indicator_arrow:
				target_indicator_arrow.visible = false
			_ensure_valid_current_target()
			_refresh_target_indicator_arrow()

	_refresh_all_fighter_cards()

func _on_combat_ended(player_won: bool) -> void:
	# Rules are final here, but the result must not cover an animation in progress.
	_match_over = true
	_player_won = player_won
	Engine.time_scale = 1.0
	_hit_stop_active = false
	_hit_stop_start_msec = 0
	if turn_indicator_arrow:
		turn_indicator_arrow.visible = false
	if target_indicator_arrow:
		target_indicator_arrow.visible = false
	if referee_sprite:
		referee_sprite.set_referee_state(RefereeAnimator.RefereeState.CHEERING if player_won else RefereeAnimator.RefereeState.WAVING)
	_update_action_buttons()

	# If a killing blow is still playing, `_on_attack_performed` shows the result
	# as soon as it finishes. Otherwise (status-effect wipe, surrender, etc.) the
	# result is shown after a short beat so the last pose is readable.
	if _presentation_busy:
		return
	await get_tree().create_timer(0.55).timeout
	if not is_inside_tree():
		return
	_show_combat_result()

## Pure flourish: the winning squad celebrates before the result card covers the
## arena. It never changes rules/HP, so a tap-through is harmless.
func _play_victory_flourish() -> void:
	if visual_controller == null or turn_manager == null:
		return
	var flexers: Array[CharacterStats] = []
	for fighter in turn_manager.player_team:
		if fighter and fighter.is_alive() and visual_controller.has_flex(fighter):
			flexers.append(fighter)
	if flexers.is_empty():
		return
	Engine.time_scale = 1.0
	for i in range(flexers.size()):
		# Stagger the poses so a 3-man squad reads as a team, not a chorus line.
		var fighter: CharacterStats = flexers[i]
		get_tree().create_timer(0.22 * float(i)).timeout.connect(func() -> void:
			if is_instance_valid(fighter) and visual_controller:
				visual_controller.play_flex(fighter)
		)
	await get_tree().create_timer(0.22 * float(flexers.size()) + 1.2).timeout

func _show_combat_result() -> void:
	if _result_shown:
		return
	_result_shown = true
	_is_animating_turn = false
	_flush_pending_defeats()
	if _player_won:
		# Let the champions flex first, then cover the arena with the result card.
		await _play_victory_flourish()
		if not is_inside_tree():
			return

	var summary_text: String = ""
	if _player_won:
		if AudioManager:
			AudioManager.play_sfx("victory")
		if is_replay_battle:
			summary_text = "Deterministic Seed #%d replayed cleanly.\n(Rewards were already claimed on the original match.)" % (encounter_seed % 100000)
		else:
			var loot: Dictionary = GameManager.record_arena_victory()
			var g_won: int = int(loot.get("gold", 500))
			var gm_won: int = int(loot.get("gems", 2))
			var lg_name: String = str(loot.get("league_name", "Bronze League"))
			summary_text = "Arena Wins: %d (%s)\nLoot Earned: +%d Gold  &  +%d Gems!" % [
				GameManager.arena_wins, lg_name, g_won, gm_won
			]
	else:
		summary_text = "Your squad fell in the Colosseum.\nLevel up, Feed, or Merge Tier 2 Mutants in your Roster — or watch the Battle Replay!"

	var result_path: String = VICTORY_SCREEN_SCENE_PATH if _player_won else DEFEAT_SCREEN_SCENE_PATH
	var result_scene: PackedScene = load(result_path) as PackedScene if ResourceLoader.exists(result_path) else null
	if result_scene:
		var result_instance: CombatResultScreen = result_scene.instantiate() as CombatResultScreen
		add_child(result_instance)
		result_instance.configure_result(_player_won, summary_text)
		result_instance.return_to_base_requested.connect(_on_retreat_pressed)
		result_instance.replay_requested.connect(_on_replay_pressed)
	else:
		if end_title_label:
			end_title_label.text = "VICTORY" if _player_won else "DEFEAT"
		if end_summary_label:
			end_summary_label.text = summary_text
		end_modal.visible = true
		_apply_end_modal_layout()

func _on_replay_pressed() -> void:
	Engine.time_scale = 1.0
	var replay_ctx: Dictionary = {
		"seed": encounter_seed,
		"player_dicts": _initial_player_dicts.duplicate(true),
		"enemy_dicts": _initial_enemy_dicts.duplicate(true)
	}
	var main_node: Node = get_node_or_null("/root/Main")
	if main_node and main_node.has_method("go_to_combat"):
		main_node.go_to_combat(replay_ctx)

func _on_retreat_pressed() -> void:
	Engine.time_scale = 1.0
	var main_node: Node = get_node_or_null("/root/Main")
	if main_node and main_node.has_method("go_to_base"):
		main_node.go_to_base()
