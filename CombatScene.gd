extends Node

# Campaign wave results are presentation-complete and never grant arena loot.
signal campaign_wave_finished(won: bool, player_team: Array[CharacterStats])
var _campaign_wave_mode := false
var _campaign_player_stats: Array[CharacterStats] = []

const MUTANTS_DATA_PATH: String = "res://Data/mutants.json"
const GAME_DATA_PATH: String = "res://Data/game_data.json"
const BLACK_KEY_SHADER_PATH: String = "res://Scripts/Shaders/BlackKeyAlpha.gdshader"

const STADIUM_FRAME_COUNT: int = 8
const STADIUM_FLIPBOOK_FPS: float = 10.0
const ARENA_FLOOR_PATH: String = "res://Assets/Environment/ArenaFloor.png"
const REFEREE_SHEET_PATH: String = "res://Assets/Environment/RefereeSheet.png"
const FG_PILLAR_PATH: String = "res://Assets/Environment/Foreground/Arena_Dark_Pillar.png"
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
# Combat-only art: never overwrite the shared World Map/Main Menu skins.
const COMBAT_PANEL_PATH: String = "res://Assets/UI/ReferenceSkin/Panel_Navy.png"
const COMBAT_BANNER_PATH: String = "res://Assets/UI/ReferenceSkin/League_Banner.png"
const COMBAT_STRIKE_PATH: String = "res://Assets/UI/ReferenceSkin/Button_Gold.png"
const COMBAT_SPECIAL_PATH: String = "res://Assets/UI/ReferenceSkin/Button_Blue.png"
const COMBAT_PORTRAIT_PATH: String = "res://Assets/UI/Combat/UI_Portrait_Frame.png"
var _combat_textures: Dictionary = {}
var _retreat_button: Button


# Strict Z-Index / Canvas Layer Hierarchy:
# 1. Stadium Flipbook (Bottom): BackgroundCanvas (layer = -10) -> AnimatedBackground (8 frames @ 10 FPS)
# 2. Arena stage: ArenaFloor (z=-5), PointLight2D x2; scene file has ArenaHall + RefereeSkeleton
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
# Attack-only presentation, independent of combat rules and HUD.
var _attack_camera_tween: Tween
var _attack_camera_home_zoom := Vector2.ONE
var _attack_light: PointLight2D
var _attack_light_target: float = 0.0
var _attack_light_amount: float = 0.0
var _attack_light_color := Color.WHITE
var _attack_light_diameter: float = 1.0
var _attack_backdrop: CanvasItem
var _attack_floor: CanvasItem
var _attack_backdrop_base := Color.WHITE
var _attack_floor_base := Color.WHITE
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
var gene_move_picker: OptionButton
var gene_attack_grid: GridContainer
var gene_chart_button: Button
var gene_chart_dialog: AcceptDialog
var _attack_button_actor: CharacterStats = null
var _pending_attack_id: String = ""
var _gene_picker_actor: CharacterStats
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

func configure_player_squad(squad: Array[Dictionary]) -> void:
	# Called before entering the tree. Opponent drafting remains normal/random;
	# a replay supplies its own snapshots and never calls this method.
	if squad.size() > 3: return
	_initial_player_dicts.clear()
	for mutant in squad:
		if not ArenaSquad.is_retired(mutant):
			_initial_player_dicts.append(mutant.duplicate(true))

## Internal campaign adapter. Caller must connect campaign_wave_finished before
## adding this scene and retain the same CharacterStats resources between waves.
## No save, campaign progress or reward is performed by this scene.
func configure_campaign_wave(squad: Array[Dictionary], enemies: Array[Dictionary], carried: Array[CharacterStats] = []) -> bool:
	if is_inside_tree() or squad.is_empty() or squad.size() > 3 or enemies.size() < 2 or enemies.size() > 3:
		return false
	if not carried.is_empty() and carried.size() != squad.size():
		return false
	var ids := {}
	var living := 0
	for i in range(squad.size()):
		var uid: Variant = squad[i].get("uid")
		if not uid is String or uid.is_empty() or ids.has(uid) or ArenaSquad.is_retired(squad[i]):
			return false
		ids[uid] = true
		if not carried.is_empty():
			if not carried[i] or carried[i].max_health < 1 or carried[i].current_health < 0 or carried[i].current_health > carried[i].max_health:
				return false
			if carried[i].is_alive():
				living += 1
	if not carried.is_empty() and living == 0:
		return false
	for enemy in enemies:
		if str(enemy.get("id", "")).is_empty() or ArenaSquad.is_retired(enemy):
			return false
	_campaign_wave_mode = true
	_initial_player_dicts = squad.duplicate(true)
	_initial_enemy_dicts = enemies.duplicate(true)
	_campaign_player_stats = carried.duplicate()
	return true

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
	var attack_layer := get_node_or_null("AttackVFXLayer") as Node2D
	if attack_layer == null:
		attack_layer = Node2D.new()
		attack_layer.name = "AttackVFXLayer"
		attack_layer.z_index = 5
		attack_layer.z_as_relative = false
		_stage.add_child(attack_layer)
	elif attack_layer.get_parent() != _stage:
		attack_layer.reparent(_stage, false)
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

	# 2. Task 4 Camera & VFX overlays (layer = 15)
	_setup_camera_and_vfx()
	_reparent_stage_nodes()

	# 3. Task 2: Arena Floor (z_index = -5), Referee (bobbing Tween), and Dynamic PointLight2Ds

	# 4. Draft or Restore Deterministic 3v3 Rosters
	# Old replay/squad entries can still contain retired IDs. Preserve the save
	# but never instantiate those entries as combat placeholders.
	_initial_player_dicts = _without_retired(_initial_player_dicts)
	_initial_enemy_dicts = _without_retired(_initial_enemy_dicts)
	if not _campaign_wave_mode:
		if _initial_player_dicts.is_empty():
			_initial_player_dicts = _pick_player_squad_mutants(3, rng)
		if _initial_player_dicts.size() < 3:
			_initial_player_dicts.append_array(_pick_league_scaled_enemies(3 - _initial_player_dicts.size(), rng, false))
		if _initial_enemy_dicts.size() < 3:
			_initial_enemy_dicts.append_array(_pick_league_scaled_enemies(3 - _initial_enemy_dicts.size(), rng))
		# Legacy arena always used the first three entries, even in replays.
		_initial_player_dicts.resize(3)
		_initial_enemy_dicts.resize(3)

	var p_team: Array[CharacterStats] = []
	var e_team: Array[CharacterStats] = []
	for i in range(_initial_player_dicts.size()):
		var p_stat: CharacterStats = _campaign_player_stats[i] if not _campaign_player_stats.is_empty() else _build_stats_from_mutant_dict(_initial_player_dicts[i])
		p_stat.formation_slot = _slot_from_index(i)
		p_team.append(p_stat)
	for i in range(_initial_enemy_dicts.size()):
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
	# A single bounded, low-opacity native/fallback field behind fighters.
	var library_embers: Control = preload("res://Scripts/UI/VFXAmbientStudy.gd").new()
	library_embers.name = "LibraryArenaEmbers"
	library_embers.set("style", 0)
	library_embers.set("loop_animation", true)
	library_embers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	library_embers.modulate.a = 0.20
	library_embers.size = DESIGN_SIZE
	library_embers.z_index = -2
	_stage.add_child(library_embers)

	# 8. Configure TurnManager
	turn_manager = get_node_or_null("TurnManager") as TurnManager
	if not turn_manager:
		turn_manager = TurnManager.new()
		turn_manager.name = "TurnManager"
		add_child(turn_manager)

	turn_manager.player_team = p_team
	turn_manager.enemy_team = e_team
	turn_manager.defer_damage_until_impact = true

	# Connect skeletal referee to combat presentation events (setup only; no rule-body change)
	var sk_ref : Node = get_node_or_null("RefereeSkeleton")
	if not sk_ref and _stage: sk_ref = _stage.get_node_or_null("RefereeSkeleton")
	if sk_ref and turn_manager and sk_ref.has_method("set_clip"):
		turn_manager.attack_performed.connect(_referee_on_attack)
		turn_manager.combat_ended.connect(_referee_on_combat_ended)


	# 9. Bind CombatVisualController (driven explicitly so Melee lunge & Ranged projectile sync with impact!)
	visual_controller = get_node_or_null("VisualController") as CombatVisualController
	if not visual_controller:
		visual_controller = CombatVisualController.new()
		visual_controller.name = "VisualController"
		add_child(visual_controller)

	_setup_attack_environment_light()
	visual_controller.attack_environment_light.connect(_on_attack_environment_light)
	visual_controller.heavy_impact_requested.connect(screen_shake)
	visual_controller.attack_vfx_layer = attack_layer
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
	turn_manager.campaign_boss_ability_triggered.connect(_on_campaign_boss_ability)
	turn_manager.combat_rule_event.connect(_on_combat_rule_event)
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
func _referee_on_attack(attacker, defender, damage, elemental_mult, was_special) -> void:
	var sk_ref := get_node_or_null("RefereeSkeleton")
	if not sk_ref and _stage: sk_ref = _stage.get_node_or_null("RefereeSkeleton")
	if is_instance_valid(sk_ref) and sk_ref.has_method("set_clip"):
		sk_ref.set_clip("Shocked")

func _referee_on_combat_ended(player_won: bool) -> void:
	var sk_ref := get_node_or_null("RefereeSkeleton")
	if not sk_ref and _stage: sk_ref = _stage.get_node_or_null("RefereeSkeleton")
	if is_instance_valid(sk_ref) and sk_ref.has_method("set_clip"):
		sk_ref.set_clip("Celebrate" if player_won else "Enjoying")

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
	# Result actions stack vertically at native phone scale; only their minimum width adapts.
	var narrow: bool = width < 420.0
	if replay_button and return_base_button:
		var row: Node = replay_button.get_parent()
		if row is BoxContainer:
			(row as BoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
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
	if combat_camera and not _is_animating_turn and not _presentation_busy:
		combat_camera.position = _viewport_size * 0.5
	# Stage fitting is unchanged; the HUD itself stays at native viewport scale.
	# Anchors, not a scaled canvas, keep mobile touch targets at least 44px.
	_ui_scale = 1.0
	if _ui_root:
		_ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_ui_root.scale = Vector2.ONE
		_ui_root.size = _viewport_size
		_layout_combat_hud_regions(_viewport_size)

func _layout_combat_hud_regions(ui_size: Vector2) -> void:
	if _ui_root == null:
		return
	var portrait: bool = ui_size.x < 640 and ui_size.y > ui_size.x
	var short_screen: bool = ui_size.y < 500
	var large: bool = ui_size.x >= 1600 and ui_size.y >= 900
	var edge: float = 12
	var banner_w: float = minf(620, ui_size.x * 0.46) if not portrait else ui_size.x - 24
	var banner_h: float = 40 if short_screen else (64 if large else 56)
	var title_top: float = 68 if portrait else (8 if short_screen else 16)
	var top_center: Control = _ui_root.get_node("TurnOrderCenter") as Control
	top_center.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	top_center.offset_left = -banner_w * 0.5
	top_center.offset_right = banner_w * 0.5
	top_center.offset_top = title_top
	top_center.offset_bottom = title_top + banner_h + (96 if not short_screen else 18)
	var banner: Control = top_center.get_node("LeagueBanner") as Control
	banner.custom_minimum_size.y = banner_h
	league_banner_label.add_theme_font_size_override("font_size", 14 if portrait or short_screen else (23 if large else 19))
	round_badge_label.add_theme_font_size_override("font_size", 9 if short_screen else (10 if portrait else 12))
	turn_order_hbox.visible = not short_screen and not portrait
	turn_order_hbox.add_theme_constant_override("separation", 6)
	exit_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	exit_button.offset_left = edge
	exit_button.offset_top = edge
	exit_button.offset_right = edge + 76
	exit_button.offset_bottom = edge + 44
	flex_button.custom_minimum_size = Vector2(64, 44)
	var flex_wrap: Control = _ui_root.get_node("TopLeftFlex") as Control
	flex_wrap.offset_left = edge + 84
	flex_wrap.offset_right = edge + 148
	flex_wrap.offset_top = edge
	flex_wrap.offset_bottom = edge + 44
	speed_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	speed_button.offset_left = -edge - 104
	speed_button.offset_right = -edge
	speed_button.offset_top = edge
	speed_button.offset_bottom = edge + 44

	var action_h: float = 64 if short_screen else (88 if large else 72)
	var stack_actions: bool = ui_size.x < 600
	var actions_w: float = minf(520 if large else 400, ui_size.x - 24)
	if short_screen:
		actions_w = minf(420, ui_size.x - 264)
	var action_center: Control = _ui_root.get_node("BottomCenterActions") as Control
	action_center.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	action_center.offset_right = -edge
	action_center.offset_left = -edge - actions_w
	var action_bottom: float = -68 if stack_actions else -edge
	action_center.offset_bottom = action_bottom
	action_center.offset_top = action_bottom - action_h * 1.7
	if gene_move_picker:
		gene_move_picker.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		gene_move_picker.offset_left = -edge - actions_w
		gene_move_picker.offset_right = -edge
		gene_move_picker.offset_bottom = action_bottom - action_h - 6
		gene_move_picker.offset_top = action_bottom - action_h - 50
		gene_move_picker.add_theme_font_size_override("font_size", 13 if short_screen else 16)
	if gene_attack_grid:
		gene_attack_grid.custom_minimum_size = Vector2(actions_w, 0)
		for child in gene_attack_grid.get_children():
			if child is Button:
				child.custom_minimum_size = Vector2(maxf(90.0, (actions_w - 6.0) * 0.5), maxf(54.0, action_h * 0.8))
	if gene_chart_button:
		gene_chart_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		gene_chart_button.position = Vector2(edge + 154, edge)
		gene_chart_button.size = Vector2(92, 44)
	var action_width: float = (actions_w - 12) * 0.5
	for button in [attack_button, special_button]:
		button.custom_minimum_size = Vector2(action_width, action_h)
		button.add_theme_font_size_override("font_size", 16 if short_screen or ui_size.x < 390 else (17 if portrait else (25 if large else 21)))
		button.add_theme_constant_override("icon_max_width", 22 if portrait or short_screen else 32)
		button.add_theme_constant_override("h_separation", 8)
	var util_row: Control = _ui_root.get_node("BottomLeftUtils") as Control
	util_row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	var utils_left: float = ui_size.x - edge - actions_w - 252 if ui_size.x >= 1000 else edge
	# Auto sits outside the hideable HUD, but shares the same native anchors and
	# position as this row. Retreat stays inside the normal hideable HUD.
	var utils_top: float = -56 if stack_actions else -56 - maxf(0, (action_h - 44) * 0.5)
	util_row.offset_left = utils_left + 124
	util_row.offset_right = utils_left + 236
	util_row.offset_top = utils_top
	util_row.offset_bottom = utils_top + 44
	if auto_button:
		auto_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		auto_button.offset_left = utils_left
		auto_button.offset_right = utils_left + 116
		auto_button.offset_top = utils_top
		auto_button.offset_bottom = utils_top + 44

	var card_w: float = clampf(ui_size.x * 0.17, 176, 260)
	var card_h: float = 148 if large else SIDE_CARD_H
	var card_top: float = clampf(ui_size.y * 0.21, 140, 210)
	var gap: int = 10
	if short_screen:
		card_w = clampf(ui_size.x * 0.24, 176, 218)
		card_top = 72 if ui_size.y < 380 else 80
		gap = 6
		card_h = minf(76, floorf((ui_size.y - action_h - 12 - 10 - card_top - 2 * gap) / 3.0))
	if portrait:
		card_w = clampf(ui_size.x * 0.29, 100, 128)
		card_h = 128
		card_top = 164
		gap = 8
	for col_name in ["PlayerCards", "EnemyCards"]:
		var column: VBoxContainer = _ui_root.get_node(col_name) as VBoxContainer
		var is_left: bool = col_name == "PlayerCards"
		column.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT if is_left else Control.PRESET_TOP_RIGHT)
		column.offset_left = edge if is_left else -edge - card_w
		column.offset_right = edge + card_w if is_left else -edge
		column.offset_top = card_top
		column.offset_bottom = card_top + card_h * 3 + gap * 2
		column.add_theme_constant_override("separation", gap)
	for entry in _side_card_panels:
		_layout_fighter_card(entry, Vector2(card_w, card_h), portrait, short_screen, large)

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

	# Stadium flipbook disabled — static ArenaHall replaces flipbook
	_update_camera_shake(delta)
	_update_attack_environment_light(delta)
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

	var center_x: float = DESIGN_SIZE.x * 0.5

	# 1. 2D Perspective Arena Floor (z_index = -5)
	arena_floor_sprite = get_node_or_null("ArenaFloor") as Sprite2D
	if not arena_floor_sprite and _stage:
		arena_floor_sprite = _stage.get_node_or_null("ArenaFloor") as Sprite2D
	if not arena_floor_sprite:
		arena_floor_sprite = Sprite2D.new()
		arena_floor_sprite.name = "ArenaFloor"
		(_stage if _stage else self).add_child(arena_floor_sprite)

	arena_floor_sprite.z_index = -5
	arena_floor_sprite.z_as_relative = false

	if ResourceLoader.exists(ARENA_FLOOR_PATH):
		var floor_tex: Texture2D = load(ARENA_FLOOR_PATH) as Texture2D
		if floor_tex:
			arena_floor_sprite.texture = floor_tex
			var target_w: float = maxf(960.0, DESIGN_SIZE.x * 0.88)
			var f_scale: float = target_w / maxf(1.0, float(floor_tex.get_width()))
			arena_floor_sprite.scale = Vector2(f_scale, f_scale * 0.92)
			# Texture has transparent padding and a deep front wall. Fit feet to
			# its visible TOP plane, not to the image bounds or wall.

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

	foreground_environment = _ensure_stage_child("ForegroundEnvironment")

	foreground_environment.z_index = 10
	foreground_environment.z_as_relative = false

	for child in foreground_environment.get_children():
		child.queue_free()

	# Dark, alpha-baked matched framing props; never key away their dark stone.
	var pillar_tex: Texture2D = load(FG_PILLAR_PATH) as Texture2D
	if pillar_tex:
		for side in range(2):
			var pillar := Sprite2D.new()
			pillar.name = "ForegroundPillarLeft" if side == 0 else "ForegroundPillarRight"
			pillar.texture = pillar_tex
			var fit: float = 310.0 / pillar_tex.get_height()
			pillar.scale = Vector2.ONE * fit
			pillar.flip_h = side == 1
			pillar.position = Vector2(42.0 if side == 0 else vp_w - 42.0, vp_h - 115.0)
			foreground_environment.add_child(pillar)

	# Top-of-Screen GPUParticles2D: Slow-Falling Glowing Embers & Arena Sparks
	arena_particles = get_node_or_null("ArenaParticles") as GPUParticles2D
	if not arena_particles and _stage:
		arena_particles = _stage.get_node_or_null("ArenaParticles") as GPUParticles2D
	if not arena_particles:
		arena_particles = GPUParticles2D.new()
		arena_particles.name = "ArenaParticles"
		(_stage if _stage else self).add_child(arena_particles)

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
	if _is_animating_turn or _presentation_busy or _match_over:
		return
	current_target = enemy_fighter
	_has_manual_target_click = true
	if AudioManager:
		AudioManager.play_button_click()
	_refresh_target_indicator_arrow()
	_refresh_all_fighter_cards()
	_update_action_buttons()
	if not _pending_attack_id.is_empty():
		_execute_combat_step(false)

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
	# A caller or replay may still supply the older catalog.
	mutants_pool = _without_retired(mutants_pool)

func _without_retired(items: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item in items:
		if item is Dictionary and not ArenaSquad.is_retired(item):
			result.append((item as Dictionary).duplicate(true))
	return result

func _pick_player_squad_mutants(count: int, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var owned_dicts: Array[Dictionary] = _without_retired(GameManager.get_all_owned_mutant_dicts())

	owned_dicts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.get("tier", 1)) != int(b.get("tier", 1)):
			return int(a.get("tier", 1)) > int(b.get("tier", 1))
		return int(a.get("level", 1)) > int(b.get("level", 1))
	)

	owned_dicts = ArenaSquad.prioritize(owned_dicts)
	var picked: Array[Dictionary] = []
	for i in range(mini(count, owned_dicts.size())):
		picked.append(owned_dicts[i].duplicate(true))
	# Temporary loaners keep arena playable for saves with fewer than three
	# available fighters; these are not written to owned inventory.
	if picked.size() < count:
		picked.append_array(_pick_league_scaled_enemies(count - picked.size(), rng, false))
	return picked

func _pick_league_scaled_enemies(count: int, rng: RandomNumberGenerator, allow_boss: bool = true) -> Array[Dictionary]:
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
			# Safe known rigged fallback, not a retired catalog ID.
			base_dict = GeneCombatRoster.catalog_entry("mutant_011")

		var e_lvl: int = rng.randi_range(min_lv, max_lv)
		var extra_lvls: int = maxi(0, e_lvl - 1)
		base_dict["level"] = e_lvl
		base_dict["hp"] = int(base_dict.get("hp", 220)) + (12 * extra_lvls)
		base_dict["attack"] = int(base_dict.get("attack", 34)) + (3 * extra_lvls)
		base_dict["defense"] = int(base_dict.get("defense", 12)) + (1 * extra_lvls)
		base_dict["speed"] = int(base_dict.get("speed", 45)) + (1 * extra_lvls)

		# 10% chance per enemy to spawn as a massive Colosseum Boss (3x HP & 3x ATK using its 4x2 HD Mutant Sheets!)
		if allow_boss and rng.randf() < 0.10:
			base_dict["is_boss"] = true
			base_dict["name"] = "[BOSS] %s" % str(base_dict.get("name", "Mutant"))
			base_dict["rarity"] = "Legendary"
			base_dict["hp"] = int(base_dict["hp"]) * 3
			base_dict["attack"] = int(base_dict["attack"]) * 3

		result.append(base_dict)

	return result

func _build_stats_from_mutant_dict(data: Dictionary) -> CharacterStats:
	var m_id: String = str(data.get("id", "mutant_011"))
	var m_name: String = str(data.get("name", "Cheester"))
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
	var source_genes: Variant = data.get("genes", [])
	if source_genes is Array:
		for gene in source_genes:
			st.genes.append(str(gene))
	st.is_boss = bool(data.get("is_boss", false))
	if _campaign_wave_mode and st.is_boss:
		st.campaign_boss_passive = str(data.get("campaign_boss_passive", ""))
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

	# Staggered feet on the stone TOP plane. Outer fighters stay inside the
	# platform ellipse and clear of the narrower side HUD columns.
	var columns: Array[float] = [0.0, 1.0, 2.0]
	var rows: Array[float] = [0.0, 1.0, 2.0]
	# Move both teams slightly toward the foreground while preserving each row.
	# Feet land at y=426/472/518; PC review should verify the arena floor edge.
	var front_y: float = 426.0
	var row_step: float = 46.0
	var column_step: float = 70.0
	var player_center_x: float = DESIGN_SIZE.x * 0.5 - 140.0
	var enemy_center_x: float = DESIGN_SIZE.x * 0.5 + 140.0
	var player_positions: Array[Vector2] = []
	var enemy_positions: Array[Vector2] = []
	for i in range(3):
		player_positions.append(Vector2(player_center_x - columns[i] * column_step, front_y + rows[i] * row_step))
		enemy_positions.append(Vector2(enemy_center_x + columns[i] * column_step, front_y + rows[i] * row_step))

	for i in range(p_team.size()):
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
		# Previously defeated allies stay absent in later campaign waves.
		if _campaign_wave_mode and not p_team[i].is_alive():
			p_slot_root.visible = false

	for i in range(e_team.size()):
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
		"ArenaFloor", "StadiumLightLeft", "StadiumLightRight",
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
	for node_name in ["ArenaFloor"]:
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
	# Larger silhouettes, with 46px depth staggering and bounded attack width.
	# Feet, not transparent texture extents, remain the scale pivot.
	var target_h: float = 164.0 if fighter.tier >= 2 else 150.0
	if fighter.is_boss:
		target_h *= 1.3
	var max_w: float = 214.0 if fighter.is_boss else 178.0
	var fit: float = anim.suggest_display_scale(target_h, max_w)
	anim.scale = Vector2(fit, fit)

func _cache_fighter_portrait(fighter: CharacterStats, anim: CombatSpriteAnimator) -> void:
	if fighter == null or anim == null:
		return
	var atlas: AtlasTexture = CombatVisualController._make_portrait(anim.idle_sheet, anim.sheet_prefix)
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
	anim.sheet_prefix = str(sheets.get("prefix", "Unrigged"))
	anim.configure_rig(str(sheets.get("rig", MutantRig.DEFAULT_RIG)), str(sheets.get("motion", MutantRig.DEFAULT_MOTION)))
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

	var bar_w: float = 92.0
	var card := PanelContainer.new()
	card.name = "FloatingBarPanel"
	card.position = Vector2(-bar_w * 0.5, -26.0)
	card.custom_minimum_size = Vector2(bar_w, 26.0)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var card_sb: StyleBox = _combat_plate(COMBAT_PANEL_PATH, 64, Vector2(7, 7), Vector2(4, 3))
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
	# Identity and exact values already live in the side cards. Keep the world
	# overlay to health/mana/status so six labels do not obscure the characters.
	name_lbl.hide()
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
	var rules_label := Label.new()
	rules_label.add_theme_font_size_override("font_size", 9)
	rules_label.add_theme_color_override("font_color", Color("a9eaff"))
	status_row.add_child(rules_label)

	var hp_bar: TextureProgressBar = UIManagerScript.create_texture_progress_bar(
		UI_HP_BAR_BG_PATH,
		UI_HP_BAR_FILL_PATH,
		Vector2(0.0, 11.0),
		float(fighter.max_health),
		float(fighter.current_health)
	)
	if not is_player:
		hp_bar.tint_progress = Color(1.0, 0.36, 0.36, 1.0)
	_skin_combat_meter(hp_bar, Color("39C969"))
	vb.add_child(hp_bar)

	var hp_txt := Label.new()
	hp_txt.hide()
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
	_skin_combat_meter(mana_bar, Color("28BDE8"))
	mana_bar.visible = false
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
		"poison_badge": poison_badge,
		"rules_label": rules_label
	}

# --- TOPMOST MGG-STYLE COMBAT UI (CanvasLayer layer = 20) ---

## Downsample once before slicing: all insets below are texture pixels at these
## target heights, and every pair stays below the smallest displayed rectangle.
func _combat_texture(path: String, height: int) -> Texture2D:
	var key: String = "%s@%d" % [path, height]
	if _combat_textures.has(key):
		return _combat_textures[key] as Texture2D
	var source: Texture2D = load(path) as Texture2D
	if source == null:
		return null
	var image: Image = source.get_image()
	if image == null or image.is_empty():
		return source
	if image.is_compressed():
		image.decompress()
	image.resize(maxi(1, int(round(float(image.get_width()) * height / image.get_height()))), height, Image.INTERPOLATE_LANCZOS)
	var texture: ImageTexture = ImageTexture.create_from_image(image)
	_combat_textures[key] = texture
	return texture

func _combat_plate(path: String, height: int, inset: Vector2, pad: Vector2 = Vector2(12, 8), tint: Color = Color.WHITE) -> StyleBoxTexture:
	var plate := StyleBoxTexture.new()
	plate.texture = _combat_texture(path, height)
	plate.texture_margin_left = inset.x
	plate.texture_margin_right = inset.x
	plate.texture_margin_top = inset.y
	plate.texture_margin_bottom = inset.y
	plate.content_margin_left = pad.x
	plate.content_margin_right = pad.x
	plate.content_margin_top = pad.y
	plate.content_margin_bottom = pad.y
	plate.modulate_color = tint
	return plate

func _setup_combat_ui(p_team: Array[CharacterStats], e_team: Array[CharacterStats]) -> void:
	var ui_theme: Theme = UIManagerScript.create_mobile_theme()
	var ui_layer: CanvasLayer = get_node_or_null("CombatUI") as CanvasLayer
	if ui_layer == null:
		ui_layer = CanvasLayer.new()
		ui_layer.name = "CombatUI"
		ui_layer.layer = 20
		add_child(ui_layer)
	_ui_root = ui_layer.get_node_or_null("CombatHudRoot") as Control
	if _ui_root == null:
		_ui_root = Control.new()
		_ui_root.name = "CombatHudRoot"
		ui_layer.add_child(_ui_root)
	_ui_root.theme = ui_theme
	_ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Keep the existing quick-exit behavior. Bottom-left RETREAT is the labelled twin.
	exit_button = Button.new()
	exit_button.name = "ExitDoorButton"
	exit_button.text = "EXIT"
	exit_button.custom_minimum_size = Vector2(76, 44)
	exit_button.add_theme_font_size_override("font_size", 13)
	exit_button.tooltip_text = "Leave arena — opens the existing retreat confirmation"
	exit_button.pressed.connect(_on_retreat_pressed)
	UIManagerScript.style_small_chrome_button(exit_button)
	_ui_root.add_child(exit_button)
	var flex_wrap := HBoxContainer.new()
	flex_wrap.name = "TopLeftFlex"
	flex_wrap.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	flex_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(flex_wrap)
	flex_button = Button.new()
	flex_button.name = "FlexButton"
	flex_button.text = "FLEX"
	flex_button.add_theme_font_size_override("font_size", 11)
	flex_button.tooltip_text = "Your champion shows off its signature pose"
	flex_button.pressed.connect(_on_flex_pressed)
	UIManagerScript.style_small_chrome_button(flex_button)
	flex_wrap.add_child(flex_button)

	var top_center_wrap := VBoxContainer.new()
	top_center_wrap.name = "TurnOrderCenter"
	top_center_wrap.add_theme_constant_override("separation", 4)
	top_center_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(top_center_wrap)
	var banner := PanelContainer.new()
	banner.name = "LeagueBanner"
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_theme_stylebox_override("panel", _combat_plate(COMBAT_BANNER_PATH, 64, Vector2(88, 18), Vector2(40, 6)))
	top_center_wrap.add_child(banner)
	league_banner_label = Label.new()
	league_banner_label.name = "LeagueBannerLabel"
	var league: Dictionary = GameManager.get_current_league()
	league_banner_label.text = "%s • %d WINS" % [str(league.get("name", "Bronze League")).to_upper(), GameManager.arena_wins]
	league_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	league_banner_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	league_banner_label.add_theme_color_override("font_color", Color("FFE082"))
	banner.add_child(league_banner_label)
	round_badge_label = Label.new()
	round_badge_label.name = "RoundBadgeLabel"
	round_badge_label.text = "ROUND 1"
	round_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	round_badge_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	round_badge_label.add_theme_color_override("font_color", Color("BAF5FF"))
	top_center_wrap.add_child(round_badge_label)
	turn_order_hbox = HBoxContainer.new()
	turn_order_hbox.name = "TurnOrderGrid"
	turn_order_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	top_center_wrap.add_child(turn_order_hbox)

	speed_button = Button.new()
	speed_button.name = "SpeedButton"
	speed_button.text = "SPEED 1x"
	speed_button.custom_minimum_size = Vector2(104, 44)
	speed_button.add_theme_font_size_override("font_size", 12)
	speed_button.pressed.connect(_on_speed_toggle_pressed)
	UIManagerScript.style_small_chrome_button(speed_button)
	_ui_root.add_child(speed_button)
	var util_row := HBoxContainer.new()
	util_row.name = "BottomLeftUtils"
	util_row.add_theme_constant_override("separation", 8)
	_ui_root.add_child(util_row)
	auto_button = Button.new()
	auto_button.theme = ui_theme
	auto_button.name = "AutoButton"
	auto_button.text = "AUTO: OFF"
	auto_button.custom_minimum_size = Vector2(116, 44)
	auto_button.add_theme_font_size_override("font_size", 12)
	auto_button.pressed.connect(_on_auto_toggle_pressed)
	UIManagerScript.style_small_chrome_button(auto_button)
	# Sibling of CombatHudRoot: HUD can hide during an attack without hiding Auto.
	ui_layer.add_child(auto_button)
	_retreat_button = Button.new()
	_retreat_button.name = "RetreatButton"
	_retreat_button.text = "RETREAT"
	_retreat_button.custom_minimum_size = Vector2(112, 44)
	_retreat_button.add_theme_font_size_override("font_size", 12)
	_retreat_button.tooltip_text = "Forfeit the match and return to sanctuary"
	_retreat_button.pressed.connect(_on_retreat_pressed)
	UIManagerScript.style_small_chrome_button(_retreat_button)
	util_row.add_child(_retreat_button)
	var strike_row := HBoxContainer.new()
	strike_row.name = "BottomCenterActions"
	strike_row.add_theme_constant_override("separation", 12)
	_ui_root.add_child(strike_row)
	attack_button = Button.new()
	attack_button.name = "StrikeButton"
	attack_button.text = "STRIKE\n+25 MANA"
	attack_button.tooltip_text = "Basic strike — generates 25 mana"
	attack_button.icon = _load_combat_hud_icon(ICON_STRIKE_PATH)
	attack_button.expand_icon = true
	attack_button.pressed.connect(_on_attack_button_pressed)
	_style_action_button(attack_button, COMBAT_STRIKE_PATH)
	special_button = Button.new()
	special_button.name = "SpecialButton"
	special_button.text = "SPECIAL\n100 MANA"
	special_button.tooltip_text = "Special strike — costs 100 mana, deals 2.5x damage"
	special_button.icon = _load_combat_hud_icon("res://Assets/UI/Icons/Icon_Shard_Cyan.png")
	special_button.expand_icon = true
	special_button.disabled = true
	special_button.pressed.connect(_on_special_button_pressed)
	_style_special_button(special_button)
	# SPECIAL immediately precedes STRIKE, matching the reference hierarchy.
	strike_row.add_child(special_button)
	strike_row.add_child(attack_button)
	gene_move_picker = OptionButton.new()
	gene_move_picker.name = "GeneMovePicker"
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		gene_move_picker.add_theme_stylebox_override(state, _combat_plate("res://Assets/UI/ReferenceSkin/Button_Bronze.png", 48, Vector2(10, 10), Vector2(14, 6), Color(1.12, 1.12, 1.12) if state in ["hover", "focus"] else Color.WHITE))
	gene_move_picker.custom_minimum_size.y = 44
	gene_move_picker.fit_to_longest_item = false
	gene_move_picker.clip_text = true
	gene_move_picker.tooltip_text = "Choose the gene attack's motion/delivery. Strike and Special keep their existing damage and mana rules; elemental damage still uses the primary element."
	gene_move_picker.item_selected.connect(_on_gene_move_selected)
	_ui_root.add_child(gene_move_picker)
	attack_button.visible = false
	special_button.visible = false
	gene_move_picker.visible = false
	gene_attack_grid = GridContainer.new()
	gene_attack_grid.name = "GeneAttackGrid"
	gene_attack_grid.columns = 2
	gene_attack_grid.add_theme_constant_override("h_separation", 6)
	gene_attack_grid.add_theme_constant_override("v_separation", 6)
	strike_row.add_child(gene_attack_grid)
	_setup_gene_chart()
	_build_fighter_side_cards(p_team, e_team)
	# No battle-log Control is created: the arena and action affordances own this band.
	_build_end_modal(_ui_root, ui_theme)
	_apply_responsive_layout()
	_apply_end_modal_layout()

# --- SIDE FIGHTER CARDS -------------------------------------------------------
var _side_card_panels: Array = []
const SIDE_CARD_W: float = 286.0
const SIDE_CARD_H: float = 124.0

func _build_fighter_side_cards(p_team: Array[CharacterStats], e_team: Array[CharacterStats]) -> void:
	_side_card_panels.clear()
	var player_col: VBoxContainer = _make_side_column("PlayerCards", Control.PRESET_TOP_LEFT)
	var enemy_col: VBoxContainer = _make_side_column("EnemyCards", Control.PRESET_TOP_RIGHT)
	for fighter in p_team:
		_side_card_panels.append(_make_fighter_card(fighter, true, player_col))
	for fighter in e_team:
		_side_card_panels.append(_make_fighter_card(fighter, false, enemy_col))

func _make_side_column(col_name: String, preset: int) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.name = col_name
	column.set_anchors_and_offsets_preset(preset)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(column)
	return column

## Tiny opaque meter textures avoid oversized legacy texture rims in 5px Mana bars.
## Keep TextureProgressBar so all existing refresh/presentation code stays unchanged.
func _skin_combat_meter(bar: TextureProgressBar, color: Color) -> void:
	for is_fill in [false, true]:
		var key: String = "meter_" + (color.to_html() if is_fill else "under")
		if not _combat_textures.has(key):
			var image := Image.create(6, 6, false, Image.FORMAT_RGBA8)
			image.fill(color if is_fill else Color("07111F"))
			for x in range(6):
				image.set_pixel(x, 0, color.lightened(0.22) if is_fill else Color("334155"))
				image.set_pixel(x, 5, color.darkened(0.2) if is_fill else Color("334155"))
			_combat_textures[key] = ImageTexture.create_from_image(image)
		if is_fill:
			bar.texture_progress = _combat_textures[key] as Texture2D
		else:
			bar.texture_under = _combat_textures[key] as Texture2D
	bar.stretch_margin_left = 1
	bar.stretch_margin_right = 1
	bar.stretch_margin_top = 1
	bar.stretch_margin_bottom = 1

func _combat_card_label(body: Control, text: String, color: Color = Color.WHITE) -> Label:
	var label := Label.new()
	label.text = text
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(label)
	return label

func _make_fighter_card(fighter: CharacterStats, is_player: bool, parent: VBoxContainer) -> Dictionary:
	var card := PanelContainer.new()
	card.name = "Card_" + str(parent.get_child_count())
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.tooltip_text = "%s • Lv.%d • %s • SPD %d • ATK %d" % [fighter.character_name, fighter.mutant_level, fighter.rarity, fighter.speed, fighter.attack]
	if not is_player:
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.gui_input.connect(func(event: InputEvent):
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				select_enemy_target(fighter)
				card.accept_event()
		)
	card.add_theme_stylebox_override("panel", _combat_plate(COMBAT_PANEL_PATH, 128, Vector2(14, 14), Vector2(12, 10), Color(0.91, 1.0, 1.0) if is_player else Color(1.0, 0.89, 0.92)))
	var body := Control.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(body)
	var frame := Control.new()
	frame.name = "PortraitFrame"
	frame.clip_contents = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(frame)
	var portrait := TextureRect.new()
	portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	portrait.offset_left = 5
	portrait.offset_right = -5
	portrait.offset_top = 5
	portrait.offset_bottom = -5
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.flip_h = not is_player
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.texture = _portrait_cache.get(fighter, null) as Texture2D
	if _black_key_material:
		portrait.material = _black_key_material
	frame.add_child(portrait)
	var frame_art := TextureRect.new()
	frame_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame_art.texture = load(COMBAT_PORTRAIT_PATH) as Texture2D
	frame_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(frame_art)
	var name_label: Label = _combat_card_label(body, fighter.character_name.to_upper())
	var rarity_colors: Dictionary = {"Common": Color("CBD5E1"), "Rare": Color("38E8FF"), "Epic": Color("C58AFF"), "Legendary": Color("FFE082")}
	var rarity_color: Color = rarity_colors.get(fighter.rarity, Color.WHITE)
	var meta_label: Label = _combat_card_label(body, "Lv.%d • %s" % [fighter.mutant_level, fighter.rarity], rarity_color)
	var hp_bar: TextureProgressBar = UIManagerScript.create_texture_progress_bar(
		UI_HP_BAR_BG_PATH, UI_HP_BAR_FILL_PATH, Vector2(0, 12), float(fighter.max_health), float(fighter.current_health))
	# Fill is green for BOTH sides; target allegiance uses the selection rim, not HP tint.
	_skin_combat_meter(hp_bar, Color("39C969"))
	body.add_child(hp_bar)
	var hp_text := Label.new()
	hp_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hp_bar.add_child(hp_text)
	var mana_bar: TextureProgressBar = UIManagerScript.create_texture_progress_bar(
		UI_MANA_BAR_BG_PATH, UI_MANA_BAR_FILL_PATH, Vector2(0, 5), float(CharacterStats.MAX_MANA), float(fighter.current_mana))
	_skin_combat_meter(mana_bar, Color("28BDE8"))
	mana_bar.visible = false
	body.add_child(mana_bar)
	var stats_label: Label = _combat_card_label(body, "SPD %d   ATK %d" % [fighter.speed, fighter.attack], Color("B8C7DE"))
	var ring := Panel.new()
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ring.offset_left = -4
	ring.offset_right = 4
	ring.offset_top = -4
	ring.offset_bottom = 4
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring_style := StyleBoxFlat.new()
	ring_style.bg_color = Color.TRANSPARENT
	ring_style.border_color = Color.TRANSPARENT
	ring_style.set_border_width_all(2)
	ring_style.set_corner_radius_all(5)
	ring.add_theme_stylebox_override("panel", ring_style)
	body.add_child(ring)
	parent.add_child(card)
	return {"fighter": fighter, "selection": ring_style, "panel": card, "body": body, "frame": frame,
		"name": name_label, "meta": meta_label, "hp_bar": hp_bar, "hp_text": hp_text,
		"mana_bar": mana_bar, "stats": stats_label, "is_player": is_player}

func _card_rect(control: Control, pos: Vector2, extent: Vector2) -> void:
	control.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	control.position = pos
	control.size = extent

func _layout_fighter_card(entry: Dictionary, extent: Vector2, portrait: bool, short_screen: bool, large: bool) -> void:
	var panel: PanelContainer = entry["panel"] as PanelContainer
	panel.custom_minimum_size = extent
	var pad: Vector2 = Vector2(8, 6) if portrait or short_screen else Vector2(12, 10)
	var style: StyleBox = panel.get_theme_stylebox("panel").duplicate() as StyleBox
	style.content_margin_left = pad.x
	style.content_margin_right = pad.x
	style.content_margin_top = pad.y
	style.content_margin_bottom = pad.y
	panel.add_theme_stylebox_override("panel", style)
	var inner: Vector2 = extent - 2 * pad
	var frame_size: float = 44 if short_screen or portrait else clampf(inner.x * 0.27, 48, 72)
	var name_label: Label = entry["name"] as Label
	var meta_label: Label = entry["meta"] as Label
	var hp_text: Label = entry["hp_text"] as Label
	var stats_label: Label = entry["stats"] as Label
	var frame: Control = entry["frame"] as Control
	var hp: Control = entry["hp_bar"] as Control
	var mana: Control = entry["mana_bar"] as Control
	name_label.add_theme_font_size_override("font_size", 9 if portrait else (10 if short_screen else (16 if large else 14)))
	meta_label.add_theme_font_size_override("font_size", 8 if portrait or short_screen else 11)
	hp_text.add_theme_font_size_override("font_size", 8 if portrait or short_screen else 10)
	stats_label.add_theme_font_size_override("font_size", 11 if large else 10)
	stats_label.visible = not portrait and not short_screen
	if portrait:
		_card_rect(frame, Vector2((inner.x - frame_size) * 0.5, 0), Vector2.ONE * frame_size)
		_card_rect(name_label, Vector2(0, 48), Vector2(inner.x, 14))
		_card_rect(meta_label, Vector2(0, 63), Vector2(inner.x, 12))
		_card_rect(hp, Vector2(0, 80), Vector2(inner.x, 14))
		_card_rect(mana, Vector2(0, 99), Vector2(inner.x, 6))
	else:
		var text_start: float = frame_size + (8 if short_screen else 10)
		var tw: float = inner.x - text_start
		# Long actual mutant names get a bounded fit before ellipsis; never let
		# Label minimum sizes push the adjacent portrait or resource bars out.
		var name_px: int = 10 if short_screen else (16 if large else 14)
		var minimum_px: int = 9 if short_screen else 11
		var font: Font = name_label.get_theme_font("font")
		while name_px > minimum_px and font.get_string_size(name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, name_px).x > tw:
			name_px -= 1
		name_label.add_theme_font_size_override("font_size", name_px)
		var is_player: bool = bool(entry.get("is_player", true))
		var tx: float = text_start if is_player else 0
		_card_rect(frame, Vector2(0 if is_player else inner.x - frame_size, maxf(0, (inner.y - frame_size) * 0.5)), Vector2.ONE * frame_size)
		_card_rect(name_label, Vector2(tx, 0), Vector2(tw, 13 if short_screen else 22))
		_card_rect(meta_label, Vector2(tx, 14 if short_screen else 24), Vector2(tw, 11 if short_screen else 16))
		_card_rect(hp, Vector2(tx, 27 if short_screen else 46), Vector2(tw, 12 if short_screen else 18))
		_card_rect(mana, Vector2(tx, 43 if short_screen else 69), Vector2(tw, 5 if short_screen else 8))
		_card_rect(stats_label, Vector2(tx, 84), Vector2(tw, 16))

## Pushes live values into the side cards. Called from _refresh_all_fighter_cards.
func _refresh_side_cards() -> void:
	var active_actor: CharacterStats = turn_manager.get_current_actor() if turn_manager else null
	for entry in _side_card_panels:
		var c: CharacterStats = entry.get("fighter") as CharacterStats
		if c == null:
			continue
		var panel: PanelContainer = entry.get("panel") as PanelContainer
		if panel == null or not is_instance_valid(panel):
			continue
		# Preserve all three slots; defeated units dim only after their death beat.
		panel.visible = true
		panel.modulate = Color(0.48, 0.50, 0.55, 0.8) if not c.is_alive() and not _pending_defeats.has(c) else Color.WHITE
		var ring: StyleBoxFlat = entry.get("selection") as StyleBoxFlat
		if ring:
			ring.border_color = Color("FFE082") if c == active_actor else Color.TRANSPARENT
			if not bool(entry.get("is_player", true)) and c == current_target and _has_manual_target_click:
				ring.border_color = Color("FF6B72")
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
		panel.tooltip_text = "%s • Lv.%d • %s\nHP %d/%d\nSPD %d • ATK %d" % [c.character_name, c.mutant_level, c.rarity, shown_hp, c.max_health, c.speed, c.attack]
		if c.shield_points > 0: panel.tooltip_text += "\nShield: %d" % c.shield_points
		if c.defense_buff_active: panel.tooltip_text += "\nIncoming attack damage -25%"
		if c.stun_turns > 0: panel.tooltip_text += "\nStunned: %d turn" % c.stun_turns

func _load_combat_hud_icon(icon_path: String) -> Texture2D:
	if ResourceLoader.exists(icon_path):
		return load(icon_path) as Texture2D
	return null

func _refresh_turn_order_bar() -> void:
	if not turn_order_hbox or not turn_manager:
		return

	if round_badge_label:
		var actor: CharacterStats = turn_manager.get_current_actor()
		round_badge_label.text = "ROUND %d • %s" % [turn_manager.current_round,
			actor.character_name.to_upper() if actor else "AWAITING TURN"]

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
		var icon_sz: float = 54.0 if is_active else 48.0
		slot.custom_minimum_size = Vector2(icon_sz, icon_sz)
		slot.clip_contents = true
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
			sb.border_color = Color("38E8FF") if is_ally else Color("F87171")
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

## Combat-only 9-slice action skins with readable hover/pressed/disabled states.
func _style_action_button(btn: Button, path: String) -> void:
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var tint := Color.WHITE
		match state:
			"hover", "focus": tint = Color(1.12, 1.12, 1.06)
			"pressed": tint = Color(0.82, 0.84, 0.88)
			"disabled": tint = Color(0.48, 0.52, 0.60)
		btn.add_theme_stylebox_override(state, _combat_plate(path, 80, Vector2(18, 18), Vector2(16, 6), tint))
	btn.add_theme_color_override("font_color", Color("FFF9E5"))
	btn.add_theme_color_override("font_outline_color", Color("241A0B"))
	btn.add_theme_constant_override("outline_size", 3)
	btn.add_theme_color_override("font_disabled_color", Color("CBD5E1"))

func _style_special_button(btn: Button) -> void:
	_style_action_button(btn, COMBAT_SPECIAL_PATH)
	btn.add_theme_color_override("font_outline_color", Color("031A27"))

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

	var btn_row := VBoxContainer.new()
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
		var rules_label: Label = ui.get("rules_label") as Label
		if rules_label:
			var markers: PackedStringArray = []
			if c.shield_points > 0: markers.append("SH %d" % c.shield_points)
			if c.defense_buff_active: markers.append("DMG -25%")
			if c.stun_turns > 0: markers.append("STUN %d" % c.stun_turns)
			rules_label.text = " ".join(markers)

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
func _setup_gene_chart() -> void:
	gene_chart_button = Button.new()
	gene_chart_button.name = "GeneRadar"
	gene_chart_button.text = "GENE RADAR"
	gene_chart_button.tooltip_text = "Show attack gene strengths and weaknesses"
	gene_chart_button.add_theme_font_size_override("font_size", 11)
	UIManagerScript.style_small_chrome_button(gene_chart_button)
	_ui_root.add_child(gene_chart_button)
	gene_chart_dialog = AcceptDialog.new()
	gene_chart_dialog.title = "GENE RADAR"
	gene_chart_dialog.ok_button_text = "CLOSE"
	gene_chart_dialog.min_size = Vector2i(360, 430)
	_ui_root.add_child(gene_chart_dialog)
	var chart_body := VBoxContainer.new()
	chart_body.add_theme_constant_override("separation", 3)
	gene_chart_dialog.add_child(chart_body)
	var legend := Label.new()
	legend.text = "ATTACK GENE → TARGET FIRST GENE\nRed: +50%  •  Yellow: +25%\nReverse arrows: −50% / −25%"
	legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chart_body.add_child(legend)
	var radar := GeneRadarView.new()
	radar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	radar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chart_body.add_child(radar)
	var explanation := Label.new()
	explanation.text = "Other matchups are neutral. Damage = attack × matchup."
	explanation.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chart_body.add_child(explanation)
	gene_chart_button.pressed.connect(_show_gene_chart)

func _show_gene_chart() -> void:
	# An explicit compact popup avoids retaining an oversized window from a
	# prior layout; VBox keeps the chart near the legend instead of stretching it.
	gene_chart_dialog.size = Vector2i(440, 520)
	gene_chart_dialog.popup_centered(Vector2i(440, 520))

func _gene_matchup_text(gene: String, strong: bool) -> String:
	var lines: PackedStringArray = []
	for entry in GeneMatchups.matchups(gene):
		var multiplier: float = float(entry["multiplier"])
		if (strong and multiplier > 1.0) or (not strong and multiplier < 1.0):
			var percent: int = int(round((multiplier - 1.0) * 100.0))
			lines.append("%s %s%d%%" % [str(entry["gene"]), "+" if percent > 0 else "", percent])
	return ", ".join(lines) if not lines.is_empty() else "None"

func _gene_chart_text() -> String:
	var lines: PackedStringArray = ["Attack gene → target's FIRST gene", ""]
	for gene in GeneMatchups.CHART.data.get("genes", []):
		lines.append("%s   Strong: %s   |   Weak: %s" % [gene, _gene_matchup_text(str(gene), true), _gene_matchup_text(str(gene), false)])
	lines.append("\nAll other matchups are neutral. Damage = attack damage × matchup.")
	return "\n".join(lines)

func _refresh_attack_buttons(actor: CharacterStats, enabled: bool) -> void:
	if not gene_attack_grid:
		return
	if _attack_button_actor != actor:
		_attack_button_actor = actor
		for child in gene_attack_grid.get_children():
			gene_attack_grid.remove_child(child)
			child.queue_free()
		if actor:
			for move in MutantMoves.for_fighter(actor):
				var button := Button.new()
				var gene: String = str(move.get("gene", ""))
				button.text = "%s (%s)\n+ %s\n− %s" % [str(move.get("name", "Attack")), gene if not gene.is_empty() else "Neutral", _gene_matchup_text(gene, true), _gene_matchup_text(gene, false)]
				button.tooltip_text = "Strong: %s\nWeak: %s\nChoose an attack, then tap a target." % [_gene_matchup_text(gene, true), _gene_matchup_text(gene, false)]
				button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				button.add_theme_font_size_override("font_size", 10)
				button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				button.custom_minimum_size = Vector2(170, 58)
				_style_action_button(button, COMBAT_STRIKE_PATH)
				var id: String = str(move.get("id", ""))
				button.pressed.connect(func() -> void: _choose_gene_attack(id))
				gene_attack_grid.add_child(button)
		if is_inside_tree():
			_apply_responsive_layout()
	for button in gene_attack_grid.get_children():
		if button is Button:
			button.disabled = not enabled

func _choose_gene_attack(attack_id: String) -> void:
	if not turn_manager or _is_animating_turn or _presentation_busy or _match_over or is_auto_battle:
		return
	var actor := turn_manager.get_current_actor()
	if not actor or not turn_manager.is_player_combatant(actor):
		return
	if not visual_controller.select_gene_move(actor, attack_id):
		return
	_pending_attack_id = attack_id
	_has_manual_target_click = false
	_refresh_target_indicator_arrow()
	if round_badge_label:
		round_badge_label.text = "CHOOSE A TARGET"

# The backdrop lives in a separate CanvasLayer: tint it and the floor, while
# a world-space light follows the actual colored glow source. Neither touches HUD.
func _setup_attack_environment_light() -> void:
	if combat_camera:
		_attack_camera_home_zoom = combat_camera.zoom
	_attack_backdrop = get_node_or_null("BackgroundCanvas/AnimatedBackground") as CanvasItem
	_attack_floor = _stage.get_node_or_null("ArenaFloor") as CanvasItem if _stage else null
	if _attack_backdrop:
		_attack_backdrop_base = _attack_backdrop.modulate
	if _attack_floor:
		_attack_floor_base = _attack_floor.modulate
	_attack_light = PointLight2D.new()
	_attack_light.name = "AttackEnvironmentLight"
	_attack_light.texture = preload("res://Assets/VFX/Attacks/SoftGlow.png")
	_attack_light.energy = 0.0
	_attack_light.enabled = false
	add_child(_attack_light)

func _on_attack_environment_light(color: Color, world_position: Vector2, strength: float, diameter: float) -> void:
	_attack_light_target = clampf(strength * 1.6, 0.0, 0.8) if _presentation_busy else 0.0
	if _attack_light_target > 0.0 and is_instance_valid(_attack_light):
		_attack_light_color = Color(color.r, color.g, color.b, 1.0)
		_attack_light.global_position = world_position
		_attack_light_diameter = maxf(diameter, 1.0)

func _update_attack_environment_light(delta: float) -> void:
	_attack_light_amount = move_toward(_attack_light_amount, _attack_light_target, maxf(delta, 0.0) * 4.5)
	if _attack_light_amount < 0.001 and _attack_light_target == 0.0:
		_attack_light_amount = 0.0
	var amount: float = _attack_light_amount
	# Multiplication darkens the arena; bounded color lift adds the VFX hue.
	var shade := Color(
		1.0 - .38 * amount + _attack_light_color.r * .16 * amount,
		1.0 - .38 * amount + _attack_light_color.g * .16 * amount,
		1.0 - .38 * amount + _attack_light_color.b * .16 * amount, 1.0)
	if is_instance_valid(_attack_backdrop):
		_attack_backdrop.modulate = _attack_backdrop_base * shade
	if is_instance_valid(_attack_floor):
		_attack_floor.modulate = _attack_floor_base * shade
	if is_instance_valid(_attack_light):
		_attack_light.enabled = amount > 0.001
		_attack_light.color = _attack_light_color
		_attack_light.energy = amount * 0.8
		var tex_width: float = float(_attack_light.texture.get_width()) if _attack_light.texture else 1.0
		_attack_light.texture_scale = clampf(_attack_light_diameter * 2.0 / maxf(tex_width, 1.0), 0.25, 8.0)

func _set_attack_presentation(active: bool, attacker: CharacterStats = null, defender: CharacterStats = null) -> void:
	if active:
		if turn_indicator_arrow: turn_indicator_arrow.visible = false
		if target_indicator_arrow: target_indicator_arrow.visible = false
	else:
		_attack_light_target = 0.0
	if _ui_root:
		_ui_root.visible = not active
	for fighter in floating_bars:
		var holder: Node2D = floating_bars[fighter].get("anchor") as Node2D
		if holder:
			holder.visible = not active
	if not combat_camera:
		return
	if _attack_camera_tween and _attack_camera_tween.is_valid():
		_attack_camera_tween.kill()
	var zoom_target: Vector2 = _attack_camera_home_zoom
	var focus: Vector2 = _viewport_size * .5
	if active:
		var move: Dictionary = visual_controller.current_gene_move(attacker) if visual_controller and attacker else {}
		var delivery: String = str(move.get("delivery", attacker.attack_type if attacker else "ranged")).to_lower()
		var is_contact: bool = delivery in ["melee", "leap"]
		var zoom_factor: float = 1.22 if is_contact else 1.08
		zoom_target = _attack_camera_home_zoom * zoom_factor
		# Zoom in place; don't pan the floor and make the mutants appear to jump.
		# The attacker moves via its own choreography, not via the camera.
	_attack_camera_tween = create_tween().set_parallel(true)
	_attack_camera_tween.tween_property(combat_camera, "zoom", zoom_target, 0.30 / _presentation_scale()).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_attack_camera_tween.tween_property(combat_camera, "position", focus, 0.30 / _presentation_scale()).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _set_combat_buttons_enabled(enabled: bool) -> void:
	if gene_attack_grid:
		for button in gene_attack_grid.get_children():
			if button is Button:
				button.disabled = not enabled
	if gene_move_picker and not enabled:
		gene_move_picker.disabled = true
	if attack_button:
		attack_button.disabled = not enabled
	if special_button and not enabled:
		special_button.disabled = true
	if flex_button and not enabled:
		flex_button.disabled = true

func _update_action_buttons() -> void:
	if attack_button: attack_button.hide()
	if special_button: special_button.hide()
	if gene_move_picker: gene_move_picker.hide()
	var actor: CharacterStats = turn_manager.get_current_actor() if turn_manager and turn_manager.combat_active else null
	var enabled: bool = actor != null and turn_manager.is_player_combatant(actor) and not is_auto_battle and not _is_animating_turn and not _presentation_busy and not _match_over
	_refresh_attack_buttons(actor if enabled else null, enabled)
	if flex_button:
		flex_button.visible = enabled and visual_controller != null and visual_controller.has_flex(actor)
		flex_button.disabled = not flex_button.visible

func _refresh_gene_picker(actor: CharacterStats, enabled: bool) -> void:
	if not gene_move_picker:
		return
	var choices: Array[Dictionary] = MutantMoves.for_fighter(actor)
	gene_move_picker.visible = not choices.is_empty()
	gene_move_picker.disabled = not enabled
	if actor == _gene_picker_actor:
		return
	_gene_picker_actor = actor
	gene_move_picker.clear()
	var chosen: Dictionary = visual_controller.current_gene_move(actor) if visual_controller else {}
	for move in choices:
		gene_move_picker.add_item("%s  ·  %s" % [str(move["gene"]), str(move["name"])])
		var index: int = gene_move_picker.item_count - 1
		gene_move_picker.set_item_metadata(index, str(move["id"]))
		if move.get("id") == chosen.get("id"):
			gene_move_picker.select(index)

func _on_gene_move_selected(index: int) -> void:
	if not gene_move_picker or gene_move_picker.disabled or not visual_controller or not turn_manager:
		return
	var actor: CharacterStats = turn_manager.get_current_actor()
	if actor != _gene_picker_actor or not turn_manager.is_player_combatant(actor):
		return
	visual_controller.select_gene_move(actor, str(gene_move_picker.get_item_metadata(index)))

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
	speed_button.text = "SPEED 2x" if is_double_speed else "SPEED 1x"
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
			auto_button.text = "AUTO: ON"
		_update_action_buttons()
		if turn_manager and turn_manager.combat_active and not _is_animating_turn:
			_schedule_next_automated_turn()

func _on_auto_toggle_pressed() -> void:
	is_auto_battle = not is_auto_battle
	auto_button.text = "AUTO: ON" if is_auto_battle else "AUTO: OFF"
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
			_execute_combat_step(false)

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

func _execute_combat_step(_use_special: bool) -> void:
	if not turn_manager or not turn_manager.combat_active or _is_animating_turn or _match_over or _presentation_busy:
		return
	var actor: CharacterStats = turn_manager.get_current_actor()
	if not actor:
		return
	var move_id: String = _pending_attack_id
	if move_id.is_empty():
		var first: Dictionary = MutantMoves.find(actor)
		move_id = str(first.get("id", ""))
	if visual_controller:
		visual_controller.select_gene_move(actor, move_id)
	turn_manager.selected_attack_id = move_id
	_pending_attack_id = ""
	_is_animating_turn = true
	_update_action_buttons()
	_ensure_valid_current_target()
	turn_manager.execute_turn(false, current_target)

func _on_round_started(_round_number: int, _turn_order: Array[CharacterStats]) -> void:
	_refresh_turn_order_bar()

func _on_turn_ready(active_combatant: CharacterStats, is_player_team: bool) -> void:
	_pending_attack_id = ""
	if is_player_team:
		_ensure_valid_current_target()
	_refresh_target_indicator_arrow()
	if not _is_animating_turn and not _presentation_busy:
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
	_set_attack_presentation(true, attacker, defender)

	# Fires on the drawn contact frame of the attack sheet (see CombatVisualController).
	var impact_fx := func() -> void:
		# Apply rules and resolve defeat at the visible contact frame.
		if turn_manager:
			turn_manager.commit_attack_impact()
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
	_set_attack_presentation(false)
	if turn_manager and turn_manager.combat_active:
		var next_actor: CharacterStats = turn_manager.get_current_actor()
		if next_actor:
			_move_turn_arrow_to_actor(next_actor, turn_manager.is_player_combatant(next_actor))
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
			var status_style: int = {"Burn": 6, "Poison": 5, "Freeze": 7}.get(status_name, -1)
			if status_style >= 0:
				visual_controller._ensure_fx_layer()
				preload("res://Scripts/UI/VFXOneShot.gd").combat_status(visual_controller._fx_layer, anim, status_style, _presentation_scale())
			if status_name == "Stun" and skipped_turn:
				visual_controller._ensure_fx_layer()
				preload("res://Scripts/UI/VFXFutureEvents.gd").combat_status_event(visual_controller._fx_layer, anim, "stun_triggered", _presentation_scale())
			if skipped_turn:
				_spawn_status_callout(anim.global_position + Vector2(0.0, -70.0), "STUNNED!" if status_name == "Stun" else "FROZEN!", Color("7FE8FF"))
			elif damage > 0:
				var scol: Color = Color("FF7B47") if status_name == "Burn" else Color("7DFF88")
				_spawn_status_callout(anim.global_position + Vector2(0.0, -70.0), "%s -%d" % [status_name.to_upper(), damage], scol)
	_refresh_all_fighter_cards()

func _on_campaign_boss_ability(combatant: CharacterStats, ability: Dictionary) -> void:
	if visual_controller and combatant:
		var anim: CombatSpriteAnimator = visual_controller.get_animator_for(combatant)
		if anim and is_instance_valid(anim):
			visual_controller._ensure_fx_layer()
			if is_instance_valid(visual_controller._fx_layer):
				var burst: Node2D = load("res://Scripts/UI/CampaignBossBurst.gd").new()
				burst.set("ability", combatant.campaign_boss_passive)
				burst.set("playback_speed", _presentation_scale())
				visual_controller._fx_layer.add_child(burst)
				burst.global_position = anim.global_position + Vector2(0.0, -52.0)
			var text := str(ability.get("name", "BOSS"))
			if int(ability.get("healed", 0)) > 0:
				preload("res://Scripts/UI/VFXOneShot.gd").combat_status(visual_controller._fx_layer, anim, 0, _presentation_scale())
			elif bool(ability.get("attack_up", false)):
				preload("res://Scripts/UI/VFXOneShot.gd").combat_status(visual_controller._fx_layer, anim, 3, _presentation_scale())
			elif bool(ability.get("shield_formed", false)):
				preload("res://Scripts/UI/VFXFutureEvents.gd").combat_status_event(visual_controller._fx_layer, anim, "shield_formed", _presentation_scale())
			elif bool(ability.get("defense_buff_applied", false)):
				preload("res://Scripts/UI/VFXFutureEvents.gd").combat_status_event(visual_controller._fx_layer, anim, "defense_buff_applied", _presentation_scale())
			if int(ability.get("healed", 0)) > 0:
				text += " +%d HP" % int(ability.healed)
			_spawn_status_callout(anim.global_position + Vector2(0.0, -80.0), text, Color("ffbf65"))
	_refresh_all_fighter_cards()

# These events are emitted only by the rules on a committed hit, never inferred
# from a generic impact. They do not apply shields or change damage themselves.
func _on_combat_rule_event(combatant: CharacterStats, event: String) -> void:
	if not visual_controller or not combatant:
		return
	var anim: CombatSpriteAnimator = visual_controller.get_animator_for(combatant)
	if not is_instance_valid(anim):
		return
	visual_controller._ensure_fx_layer()
	if event == "shield_broken":
		preload("res://Scripts/UI/VFXFutureEvents.gd").combat_status_event(visual_controller._fx_layer, anim, event, _presentation_scale())
		_spawn_status_callout(anim.global_position + Vector2(0.0, -70.0), "SHIELD BROKEN", Color("a9eaff"))
	elif event == "armor_deflected":
		var height: float = anim.get_world_visual_height()
		preload("res://Scripts/UI/VFXFutureEvents.gd").armor_deflected(visual_controller._fx_layer, anim.global_position + Vector2(0, -height * 0.53), height * 1.5, anim.flip_h)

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
	if auto_button:
		auto_button.hide()
	_is_animating_turn = false
	_flush_pending_defeats()
	if visual_controller:
		await visual_controller.wait_for_defeat_presentations()
		if not is_inside_tree():
			return
	if _player_won:
		# Let the champions flex first, then cover the arena with the result card.
		await _play_victory_flourish()
		if not is_inside_tree():
			return

	# Campaign has its own controller and transaction: never fall through to
	# the normal arena victory, DNA, replay or result-screen reward paths.
	if _campaign_wave_mode:
		campaign_wave_finished.emit(_player_won, turn_manager.player_team.duplicate())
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

	# Replays are presentation only. Loaners have no owned UID and are ignored.
	if not is_replay_battle:
		var reward_uids: Array = []
		for member in _initial_player_dicts:
			if member is Dictionary and member.get("uid") is String:
				reward_uids.append(member.uid)
		var mutant_reward: Dictionary = GameManager.award_mutant_battle_rewards(reward_uids, _player_won)
		if mutant_reward.get("ok", false):
			var dna_count: int = int(mutant_reward.get("dna_awarded", 0))
			var xp_count: int = int(mutant_reward.get("xp_awarded", 0))
			if _player_won:
				summary_text += "\nBattle XP: %d mutant(s); Breed DNA: %d mutant(s)." % [xp_count, dna_count]
			else:
				summary_text += "\nBreed DNA: %d mutant(s)." % dna_count
			if not mutant_reward.get("primary_written", false):
				summary_text += "\nWarning: primary save failed; backup written."
		else:
			summary_text += "\nMutant rewards could not be saved."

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
