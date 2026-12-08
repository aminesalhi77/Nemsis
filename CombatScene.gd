extends Node

const MUTANTS_DATA_PATH: String = "res://Data/mutants.json"
const GAME_DATA_PATH: String = "res://Data/game_data.json"
const WARRIOR_SHEET_PATH: String = "res://warrior_sheet.png"
const BLACK_KEY_SHADER_PATH: String = "res://Scripts/Shaders/BlackKeyAlpha.gdshader"

const STADIUM_FRAME_COUNT: int = 8
const STADIUM_FLIPBOOK_FPS: float = 10.0
const ARENA_FLOOR_PATH: String = "res://Assets/Environment/ArenaFloor.png"
const REFEREE_SHEET_PATH: String = "res://Assets/Environment/RefereeSheet.png"
const FG_PILLAR_PATH: String = "res://Assets/Environment/Foreground/BrokenStonePillar.png"
const FG_FENCE_PATH: String = "res://Assets/Environment/Foreground/NeonSciFiFence.png"
const BOSS_SPRITE_PATH: String = "res://Assets/Mutants/boss_sprite.png"
const ICON_BURN_PATH: String = "res://Assets/UI/icon_burn.png"
const ICON_FREEZE_PATH: String = "res://Assets/UI/icon_freeze.png"
const ICON_POISON_PATH: String = "res://Assets/UI/icon_poison.png"
const VS_INTRO_SCENE_PATH: String = "res://Scenes/UI/VSIntroScreen.tscn"
const RefereeAnimatorScript = preload("res://Scripts/Managers/RefereeAnimator.gd")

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
var _enemy_hitboxes: Dictionary = {} # CharacterStats -> Control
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

func _exit_tree() -> void:
	# Always restore Engine.time_scale to 1.0 when leaving CombatScene
	Engine.time_scale = 1.0

func _ready() -> void:
	Engine.time_scale = 1.0
	_ensure_data_loaded()
	_init_black_key_shader()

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

	# 9. Bind CombatVisualController (driven explicitly so Melee lunge & Ranged projectile sync with impact!)
	visual_controller = get_node_or_null("VisualController") as CombatVisualController
	if not visual_controller:
		visual_controller = CombatVisualController.new()
		visual_controller.name = "VisualController"
		add_child(visual_controller)

	visual_controller.manual_attack_choreography = true
	visual_controller.bind_teams(turn_manager, player_animators, enemy_animators)

	# 10. Build Combat UI (Topmost Layer: layer = 20)
	_setup_combat_ui(p_team, e_team)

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

	var league_info: Dictionary = GameManager.get_current_league()
	var mode_tag: String = "[BATTLE REPLAY — Seed #%d]" % (encounter_seed % 100000) if is_replay_battle else "[%s]" % str(league_info.get("name", "Bronze League")).to_upper()
	_append_log("=== NEMSIS COLOSSEUM 3v3 %s ===" % mode_tag)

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

func _process(delta: float) -> void:
	# Wall-clock watchdog (Time.get_ticks_msec()): never allow hit-stop to hold Engine.time_scale < 1.0 beyond 120ms!
	if Engine.time_scale < 1.0 or _hit_stop_active:
		var now_ms: int = Time.get_ticks_msec()
		if _hit_stop_start_msec <= 0 or (now_ms - _hit_stop_start_msec) > 120:
			Engine.time_scale = 1.0
			_hit_stop_active = false
			_hit_stop_start_msec = 0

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
	if ResourceLoader.exists(BLACK_KEY_SHADER_PATH):
		var shd: Shader = load(BLACK_KEY_SHADER_PATH) as Shader
		if shd:
			_black_key_material = ShaderMaterial.new()
			_black_key_material.shader = shd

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

	# Subtle camera breathing on the full-screen TextureRect
	_bg_anim_time += delta * background_pulse_speed
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	animated_background.pivot_offset = vp_size * 0.5
	var base_overscan: float = 1.04
	var pulse_zoom: float = base_overscan + sin(_bg_anim_time * 0.75) * background_zoom_pulse
	animated_background.scale = Vector2(pulse_zoom, pulse_zoom)
	animated_background.position = Vector2(
		sin(_bg_anim_time * 0.50) * background_pan_amount.x,
		cos(_bg_anim_time * 0.38) * background_pan_amount.y
	)

# --- TASK 2: ARENA FLOOR (z = -5), FLOATING REFEREE & DYNAMIC POINTLIGHT2D STADIUM LIGHTS ---

func _setup_arena_floor_referee_and_lights() -> void:
	var vp_rect: Rect2 = get_viewport().get_visible_rect()
	var center_x: float = vp_rect.size.x * 0.5 if vp_rect.size.x > 0.0 else 576.0

	# 1. 2D Perspective Arena Floor (z_index = -5)
	arena_floor_sprite = get_node_or_null("ArenaFloor") as Sprite2D
	if not arena_floor_sprite:
		arena_floor_sprite = Sprite2D.new()
		arena_floor_sprite.name = "ArenaFloor"
		add_child(arena_floor_sprite)

	arena_floor_sprite.z_index = -5
	arena_floor_sprite.z_as_relative = false
	if _black_key_material:
		arena_floor_sprite.material = _black_key_material

	if ResourceLoader.exists(ARENA_FLOOR_PATH):
		var floor_tex: Texture2D = load(ARENA_FLOOR_PATH) as Texture2D
		if floor_tex:
			arena_floor_sprite.texture = floor_tex
			var target_w: float = maxf(960.0, vp_rect.size.x * 0.88)
			var f_scale: float = target_w / maxf(1.0, float(floor_tex.get_width()))
			arena_floor_sprite.scale = Vector2(f_scale, f_scale * 0.92)
			arena_floor_sprite.position = Vector2(center_x, 420.0)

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
	if _black_key_material:
		referee_sprite.material = _black_key_material

	var ref_base_y: float = 205.0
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
	stadium_light_right.position = Vector2(vp_rect.size.x - 180.0 if vp_rect.size.x > 0.0 else 972.0, 95.0)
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
	var vp_rect: Rect2 = get_viewport().get_visible_rect()
	var vp_w: float = vp_rect.size.x if vp_rect.size.x > 0.0 else 1152.0
	var vp_h: float = vp_rect.size.y if vp_rect.size.y > 0.0 else 648.0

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
	arena_particles.position = Vector2(vp_w * 0.5, -12.0)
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
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	if vp_size.x <= 0.0:
		vp_size = Vector2(1152.0, 648.0)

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
	_refresh_target_indicator_arrow()
	_refresh_all_fighter_cards()
	_update_action_buttons()

func _ensure_valid_current_target() -> void:
	if not turn_manager:
		current_target = null
		return
	if current_target and current_target.is_alive() and turn_manager.enemy_team.has(current_target):
		return
	current_target = turn_manager.get_first_alive(turn_manager.enemy_team)

func _refresh_target_indicator_arrow() -> void:
	if not target_indicator_arrow:
		return

	if not turn_manager or not turn_manager.combat_active:
		target_indicator_arrow.visible = false
		return

	if not current_target or not current_target.is_alive():
		# Hide cleanly if target is dead until next valid target selection / turn start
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
	var y_off: float = -124.0 if current_target.is_boss else -112.0
	var base_pos: Vector2 = anchor_node.global_position + Vector2(0.0, y_off)

	if _target_arrow_bob_tween and _target_arrow_bob_tween.is_valid():
		_target_arrow_bob_tween.kill()

	target_indicator_arrow.position = base_pos
	_target_arrow_bob_tween = create_tween().set_loops()
	_target_arrow_bob_tween.tween_property(target_indicator_arrow, "position:y", base_pos.y - 10.0, 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_target_arrow_bob_tween.tween_property(target_indicator_arrow, "position:y", base_pos.y + 4.0, 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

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
	if not turn_indicator_arrow or not visual_controller or not actor:
		return
	var anim: CombatSpriteAnimator = visual_controller.get_animator_for(actor)
	if not anim:
		turn_indicator_arrow.visible = false
		return

	turn_indicator_arrow.visible = true
	turn_indicator_arrow.modulate = Color("63f2ff") if is_player_team else Color("ff7898")
	var base_pos: Vector2 = anim.global_position + Vector2(0.0, -92.0)

	if _arrow_bob_tween and _arrow_bob_tween.is_valid():
		_arrow_bob_tween.kill()

	var move_tw: Tween = create_tween()
	move_tw.tween_property(turn_indicator_arrow, "position", base_pos, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await move_tw.finished

	if not is_instance_valid(turn_indicator_arrow) or not turn_indicator_arrow.visible:
		return

	_arrow_bob_tween = create_tween().set_loops()
	_arrow_bob_tween.tween_property(turn_indicator_arrow, "position:y", base_pos.y - 12.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_arrow_bob_tween.tween_property(turn_indicator_arrow, "position:y", base_pos.y + 4.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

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
	var vp_center: Vector2 = get_viewport().get_visible_rect().size * 0.5
	if vp_center.x <= 0.0:
		vp_center = Vector2(576.0, 324.0)
	var focus_pos: Vector2 = atk_anim.global_position if atk_anim else vp_center

	var zoom_dur: float = 0.22 if not is_double_speed else 0.14
	var hold_dur: float = 0.50 if not is_double_speed else 0.30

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
				"name": "Cyber Vanguard #%d" % (i + 1),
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

		# Task 8: 10% chance per enemy to spawn as a massive Colosseum Boss (3x HP & 3x ATK + boss_sprite.png!)
		if rng.randf() < 0.10:
			base_dict["is_boss"] = true
			base_dict["name"] = "[BOSS] Abyssal Overlord"
			base_dict["rarity"] = "Legendary"
			base_dict["hp"] = int(base_dict["hp"]) * 3
			base_dict["attack"] = int(base_dict["attack"]) * 3

		result.append(base_dict)

	return result

func _build_stats_from_mutant_dict(data: Dictionary) -> CharacterStats:
	var m_id: String = str(data.get("id", "mutant_000"))
	var m_name: String = str(data.get("name", "Unknown Mutant"))
	var m_family: String = str(data.get("family", "Pyroclast"))
	var m_atk_type: String = str(data.get("attack_type", ""))
	var m_tier: int = int(data.get("tier", 1))
	var m_level: int = int(data.get("level", 1))
	var m_rarity: String = str(data.get("rarity", "Common"))
	var hp: int = int(data.get("hp", 200))
	var atk: int = int(data.get("attack", 30))
	var def_val: int = int(data.get("defense", 10))
	var spd: int = int(data.get("speed", 50))
	var m_trait: String = str(data.get("trait", "Stoic"))
	var elem_enum: CharacterStats.Element = _parse_element(str(data.get("element", "Neutral")))

	var st := CharacterStats.new(
		m_name, hp, atk, def_val, spd, elem_enum, m_id, m_family, m_trait, m_tier, m_level, m_rarity, m_atk_type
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

func _resolve_mutant_sprite_sheet(fighter: CharacterStats, fallback_sheet: Texture2D) -> Texture2D:
	if fighter.is_boss and ResourceLoader.exists(BOSS_SPRITE_PATH):
		var boss_tex: Texture2D = load(BOSS_SPRITE_PATH) as Texture2D
		if boss_tex:
			return boss_tex
	var file_stem: String = fighter.character_name.replace(" ", "_").replace("-", "_")
	var candidate_folders: Array[String] = [fighter.rarity, "Legendary", "Epic", "Rare", "Common"]
	for folder in candidate_folders:
		var path: String = "res://Assets/Mutants/%s/%s.png" % [folder, file_stem]
		if ResourceLoader.exists(path):
			var tex: Texture2D = load(path) as Texture2D
			if tex:
				return tex
	return fallback_sheet

# --- STAGGERED 3v3 FIGHTER FORMATIONS (Vanguard, Center, Flank on Arena Floor, z_index = 0) ---

func _setup_team_sprites(p_team: Array[CharacterStats], e_team: Array[CharacterStats]) -> void:
	player_animators.clear()
	enemy_animators.clear()
	_enemy_hitboxes.clear()

	var fallback_sheet: Texture2D = load(WARRIOR_SHEET_PATH) as Texture2D

	var p_container: Node2D = get_node_or_null("PlayerTeamSprites") as Node2D
	if not p_container:
		p_container = Node2D.new()
		p_container.name = "PlayerTeamSprites"
		add_child(p_container)
	p_container.z_index = 0
	p_container.z_as_relative = false
	p_container.y_sort_enabled = true
	for child in p_container.get_children():
		child.free()

	var e_container: Node2D = get_node_or_null("EnemyTeamSprites") as Node2D
	if not e_container:
		e_container = Node2D.new()
		e_container.name = "EnemyTeamSprites"
		add_child(e_container)
	e_container.z_index = 0
	e_container.z_as_relative = false
	e_container.y_sort_enabled = true
	for child in e_container.get_children():
		child.free()

	# Staggered side-view arena stage coordinates (Vanguard forward, Center mid, Flank rear-outer)
	var player_positions: Array[Vector2] = [
		Vector2(455, 335), # Vanguard (Front)
		Vector2(360, 385), # Center (Mid)
		Vector2(270, 435)  # Flank (Back/Outer)
	]
	var enemy_positions: Array[Vector2] = [
		Vector2(695, 335), # Vanguard (Front, facing left)
		Vector2(790, 385), # Center (Mid, facing left)
		Vector2(880, 435)  # Flank (Back/Outer, facing left)
	]
	var slot_titles: Array[String] = ["VANGUARD", "CENTER", "FLANK"]

	for i in range(3):
		# Wrap every player CombatSpriteAnimator inside FighterSlotRoot Node2D with animator at Vector2.ZERO!
		var p_slot_root := Node2D.new()
		p_slot_root.name = "FighterSlotRoot_Player%d" % (i + 1)
		p_slot_root.position = player_positions[i]
		p_container.add_child(p_slot_root)

		var p_anim := CombatSpriteAnimator.new()
		p_anim.name = "PlayerSprite%d" % (i + 1)
		p_anim.position = Vector2.ZERO
		p_slot_root.add_child(p_anim)

		var p_sheet: Texture2D = _resolve_mutant_sprite_sheet(p_team[i], fallback_sheet)
		_configure_animator_sheet(p_anim, p_sheet, p_sheet != fallback_sheet, p_team[i].element)
		p_anim.flip_h = false # Player faces right
		var p_scale: float = _compute_fighter_scale(p_sheet, p_team[i].tier)
		p_anim.scale = Vector2(p_scale, p_scale)
		_attach_formation_pedestal_label(p_slot_root, "%s | Lv.%d" % [slot_titles[i], p_team[i].mutant_level], Color("7fd4ff"))
		player_animators.append(p_anim)

		# Wrap every enemy CombatSpriteAnimator inside FighterSlotRoot Node2D + clickable Control hitbox!
		var e_slot_root := Node2D.new()
		e_slot_root.name = "FighterSlotRoot_Enemy%d" % (i + 1)
		e_slot_root.position = enemy_positions[i]
		e_container.add_child(e_slot_root)

		var e_anim := CombatSpriteAnimator.new()
		e_anim.name = "EnemySprite%d" % (i + 1)
		e_anim.position = Vector2.ZERO
		e_slot_root.add_child(e_anim)

		var e_sheet: Texture2D = _resolve_mutant_sprite_sheet(e_team[i], fallback_sheet)
		_configure_animator_sheet(e_anim, e_sheet, e_sheet != fallback_sheet, e_team[i].element, e_team[i].is_boss)
		e_anim.flip_h = true # Enemy faces left
		var e_scale: float = _compute_fighter_scale(e_sheet, e_team[i].tier)
		if e_team[i].is_boss:
			e_scale *= 1.38
			if _black_key_material:
				e_anim.material = _black_key_material
		e_anim.scale = Vector2(e_scale, e_scale)
		var e_tag: String = "BOSS | Lv.%d" % e_team[i].mutant_level if e_team[i].is_boss else "%s | Lv.%d" % [slot_titles[i], e_team[i].mutant_level]
		_attach_formation_pedestal_label(e_slot_root, e_tag, Color("ff5c74") if e_team[i].is_boss else Color("ff9eb5"))
		_attach_enemy_target_hitbox(e_slot_root, e_team[i])
		enemy_animators.append(e_anim)

func _attach_enemy_target_hitbox(slot_root: Node2D, enemy_fighter: CharacterStats) -> void:
	var hitbox := Control.new()
	hitbox.name = "TargetHitbox"
	var hb_size: Vector2 = Vector2(150.0, 165.0) if enemy_fighter.is_boss else Vector2(124.0, 140.0)
	hitbox.position = Vector2(-hb_size.x * 0.5, -hb_size.y * 0.55)
	hitbox.size = hb_size
	hitbox.mouse_filter = Control.MOUSE_FILTER_STOP
	hitbox.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hitbox.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			select_enemy_target(enemy_fighter)
			hitbox.accept_event()
		elif event is InputEventScreenTouch and event.pressed:
			select_enemy_target(enemy_fighter)
			hitbox.accept_event()
	)
	slot_root.add_child(hitbox)
	_enemy_hitboxes[enemy_fighter] = hitbox

func _configure_animator_sheet(
	anim: CombatSpriteAnimator,
	sheet: Texture2D,
	is_custom_mutant_sheet: bool,
	elem: CharacterStats.Element,
	is_boss_sheet: bool = false
) -> void:
	anim.texture_sheet = sheet
	anim.texture = sheet
	anim.hframes = 7 if is_boss_sheet else 8
	anim.vframes = 4
	if is_boss_sheet:
		anim.idle_row = 0
		anim.attack_row = 1
		anim.hurt_row = 2
		anim.defeat_row = 3
		anim.frame_counts_per_row = [7, 7, 7, 7]
		anim.modulate = Color.WHITE
	elif is_custom_mutant_sheet:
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
			var target_h: float = 132.0 if tier >= 2 else 116.0
			return clampf(target_h / frame_h, 0.32, 0.95)
	return 0.45 if tier >= 2 else 0.40

func _attach_formation_pedestal_label(slot_root: Node2D, slot_text: String, col: Color) -> void:
	var existing: Label = slot_root.get_node_or_null("FormationTag") as Label
	if not existing:
		existing = Label.new()
		existing.name = "FormationTag"
		existing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		existing.position = Vector2(-90.0, 56.0)
		existing.custom_minimum_size = Vector2(180.0, 22.0)
		existing.mouse_filter = Control.MOUSE_FILTER_IGNORE
		existing.add_theme_font_size_override("font_size", 12)
		existing.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
		existing.add_theme_constant_override("shadow_offset_x", 1)
		existing.add_theme_constant_override("shadow_offset_y", 1)
		slot_root.add_child(existing)
	existing.text = slot_text
	existing.add_theme_color_override("font_color", col)

# --- TOPMOST COMBAT UI (CanvasLayer layer = 20) ---

func _setup_combat_ui(p_team: Array[CharacterStats], e_team: Array[CharacterStats]) -> void:
	hud_cards.clear()
	var ui_theme: Theme = UIManagerScript.create_mobile_theme()

	var ui_layer := CanvasLayer.new()
	ui_layer.name = "CombatUI"
	ui_layer.layer = 20
	add_child(ui_layer)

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

	var bottom_panel := PanelContainer.new()
	bottom_panel.theme = ui_theme
	bottom_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_panel.offset_left = 12.0
	bottom_panel.offset_right = -12.0
	bottom_panel.offset_top = -152.0
	bottom_panel.offset_bottom = -10.0
	ui_layer.add_child(bottom_panel)

	var bottom_hbox := HBoxContainer.new()
	bottom_hbox.add_theme_constant_override("separation", 12)
	bottom_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bottom_panel.add_child(bottom_hbox)

	var scroll := ScrollContainer.new()
	scroll.name = "LogScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_stretch_ratio = 1.25
	bottom_hbox.add_child(scroll)

	log_label = Label.new()
	log_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_label.add_theme_font_size_override("font_size", 13)
	log_label.add_theme_color_override("font_color", Color("93C5FD"))
	scroll.add_child(log_label)

	var controls_col := VBoxContainer.new()
	controls_col.alignment = BoxContainer.ALIGNMENT_CENTER
	controls_col.add_theme_constant_override("separation", 8)
	controls_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	controls_col.size_flags_stretch_ratio = 1.0
	bottom_hbox.add_child(controls_col)

	# Row 1: Action Buttons (Strike & Special) — responsive SIZE_EXPAND_FILL + clip_text = true
	var strike_row := HBoxContainer.new()
	strike_row.add_theme_constant_override("separation", 8)
	strike_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strike_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	controls_col.add_child(strike_row)

	attack_button = Button.new()
	attack_button.text = "Strike (+25 Mana)"
	attack_button.clip_text = true
	attack_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	attack_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	attack_button.pressed.connect(_on_attack_button_pressed)
	strike_row.add_child(attack_button)

	special_button = Button.new()
	special_button.text = "Special (2.5x)"
	special_button.clip_text = true
	special_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	special_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	special_button.disabled = true
	special_button.pressed.connect(_on_special_button_pressed)
	_style_special_button(special_button)
	strike_row.add_child(special_button)

	# Row 2: Utility Buttons (Speed, Auto, Retreat) — responsive SIZE_EXPAND_FILL
	var util_row := HBoxContainer.new()
	util_row.add_theme_constant_override("separation", 8)
	util_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	util_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	controls_col.add_child(util_row)

	speed_button = Button.new()
	speed_button.text = "Speed: 1x"
	speed_button.clip_text = true
	speed_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speed_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	speed_button.pressed.connect(_on_speed_toggle_pressed)
	util_row.add_child(speed_button)

	auto_button = Button.new()
	auto_button.text = "Auto: OFF"
	auto_button.clip_text = true
	auto_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	auto_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	auto_button.pressed.connect(_on_auto_toggle_pressed)
	util_row.add_child(auto_button)

	retreat_button = Button.new()
	retreat_button.text = "Retreat"
	retreat_button.clip_text = true
	retreat_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	retreat_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	retreat_button.pressed.connect(_on_retreat_pressed)
	util_row.add_child(retreat_button)

	_build_end_modal(ui_layer, ui_theme)

func _style_special_button(btn: Button) -> void:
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
	card_sb.bg_color = Color("0F172A")
	card_sb.bg_color.a = 0.94
	card_sb.border_color = Color("3B82F6") if is_player else Color("475569")
	card_sb.set_border_width_all(2)
	card_sb.set_corner_radius_all(10)
	card_sb.content_margin_left = 8.0
	card_sb.content_margin_right = 8.0
	card_sb.content_margin_top = 5.0
	card_sb.content_margin_bottom = 5.0
	card.add_theme_stylebox_override("panel", card_sb)

	if not is_player:
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				select_enemy_target(fighter)
				card.accept_event()
			elif event is InputEventScreenTouch and event.pressed:
				select_enemy_target(fighter)
				card.accept_event()
		)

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

	# Task 7: Status Effect Icons Row directly under the Health Bar
	var status_row := HBoxContainer.new()
	status_row.name = "StatusIconsRow"
	status_row.add_theme_constant_override("separation", 6)
	status_row.custom_minimum_size = Vector2(0, 18)
	vbox.add_child(status_row)

	var burn_badge: HBoxContainer = _create_status_badge(ICON_BURN_PATH, Color("ff7b47"))
	var freeze_badge: HBoxContainer = _create_status_badge(ICON_FREEZE_PATH, Color("7fe8ff"))
	var poison_badge: HBoxContainer = _create_status_badge(ICON_POISON_PATH, Color("7dff88"))
	status_row.add_child(burn_badge)
	status_row.add_child(freeze_badge)
	status_row.add_child(poison_badge)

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
		"mana_text": mana_text,
		"burn_badge": burn_badge,
		"freeze_badge": freeze_badge,
		"poison_badge": poison_badge
	}
	return card

func _create_status_badge(icon_path: String, tint_col: Color) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.visible = false
	hb.add_theme_constant_override("separation", 2)

	var icon_rect := TextureRect.new()
	icon_rect.custom_minimum_size = Vector2(16, 16)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if _black_key_material:
		icon_rect.material = _black_key_material
	if ResourceLoader.exists(icon_path):
		icon_rect.texture = load(icon_path) as Texture2D
	hb.add_child(icon_rect)

	var turns_lbl := Label.new()
	turns_lbl.name = "TurnsLabel"
	turns_lbl.add_theme_font_size_override("font_size", 10)
	turns_lbl.add_theme_color_override("font_color", tint_col)
	hb.add_child(turns_lbl)
	return hb

func _update_status_badge(badge: HBoxContainer, turns: int, short_name: String) -> void:
	if not badge:
		return
	badge.visible = turns > 0
	if turns > 0:
		var lbl: Label = badge.get_node_or_null("TurnsLabel") as Label
		if lbl:
			lbl.text = "%s(%d)" % [short_name, turns]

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

		_update_status_badge(ui.get("burn_badge") as HBoxContainer, c.burn_turns, "BRN")
		_update_status_badge(ui.get("freeze_badge") as HBoxContainer, c.freeze_turns, "FRZ")
		_update_status_badge(ui.get("poison_badge") as HBoxContainer, c.poison_turns, "PSN")

		if not c.is_alive():
			panel.modulate = Color(0.50, 0.50, 0.56, 0.70)
			sb.border_color = Color("334155")
			sb.set_border_width_all(1)
		elif c == active_actor:
			panel.modulate = Color.WHITE
			sb.border_color = Color("ffd86b")
			sb.set_border_width_all(3)
		elif not is_player and c == current_target:
			panel.modulate = Color.WHITE
			sb.border_color = Color("EF4444")
			sb.set_border_width_all(3)
		else:
			panel.modulate = Color.WHITE
			sb.border_color = Color("3B82F6") if is_player else Color("475569")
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
	if actor_is_player:
		var tgt_name: String = current_target.character_name if (current_target and current_target.is_alive()) else "Enemy"
		attack_button.text = "Strike -> %s" % tgt_name
	else:
		attack_button.text = "Enemy Turn: %s" % actor.character_name

	if actor_is_player and actor.can_use_special() and not is_auto_battle:
		special_button.disabled = false
		special_button.text = "SPECIAL 2.5x!"
	else:
		special_button.disabled = true
		special_button.text = "Special (100 Mana)"

# --- SPEED, AUTO-BATTLE, CINEMATIC ULTIMATES & COMBAT EXECUTION ---

func _get_step_delay() -> float:
	return 0.26 if is_double_speed else 0.55

func _on_speed_toggle_pressed() -> void:
	is_double_speed = not is_double_speed
	speed_button.text = "Speed: 2x" if is_double_speed else "Speed: 1x"
	if visual_controller:
		visual_controller.set_combat_speed_scale(2.0 if is_double_speed else 1.0)
	if referee_sprite:
		referee_sprite.fps = 14.0 if is_double_speed else 8.0

func _on_auto_toggle_pressed() -> void:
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

func _on_round_started(round_number: int, turn_order: Array[CharacterStats]) -> void:
	var order_names: PackedStringArray = PackedStringArray()
	for f in turn_order:
		order_names.append("%s(%d)" % [f.character_name, f.speed])
	_append_log("\n--- Round %d | Speed Order: %s ---" % [round_number, " -> ".join(order_names)])

func _on_turn_ready(active_combatant: CharacterStats, is_player_team: bool) -> void:
	# Clean fallback: if current_target died before the player's turn starts, hide old arrow & select first alive enemy!
	if is_player_team:
		_ensure_valid_current_target()
	_refresh_target_indicator_arrow()

	var team_tag: String = "ALLY" if is_player_team else "ENEMY"
	if round_banner_label and turn_manager:
		round_banner_label.text = "Round %d  |  Active Turn: [%s] %s (%s | SPD %d | Mana %d/100)" % [
			turn_manager.current_round,
			team_tag,
			active_combatant.character_name,
			active_combatant.attack_type,
			active_combatant.speed,
			active_combatant.current_mana
		]
	_move_turn_arrow_to_actor(active_combatant, is_player_team)
	_refresh_all_fighter_cards()

func _on_turn_ended_without_attack(_actor: CharacterStats, _reason: String) -> void:
	Engine.time_scale = 1.0
	_hit_stop_active = false
	_hit_stop_start_msec = 0
	_is_animating_turn = false
	_ensure_valid_current_target()
	_refresh_target_indicator_arrow()
	_refresh_all_fighter_cards()
	_update_action_buttons()

	if is_auto_battle and turn_manager and turn_manager.combat_active:
		await get_tree().create_timer(0.16 if is_double_speed else 0.28).timeout
		_trigger_auto_step()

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

	var impact_fx := func() -> void:
		if involves_legendary or was_special:
			screen_shake(legendary_shake_intensity, legendary_shake_duration)
		else:
			screen_shake(light_shake_intensity, light_shake_duration)
		_trigger_damage_flash(involves_legendary or was_special)
		_refresh_all_fighter_cards()
		_refresh_target_indicator_arrow()
		await _trigger_hit_stop()

	if visual_controller:
		await visual_controller.play_attack_sequence(attacker, defender, damage, elemental_mult, was_special, impact_fx)
	else:
		await impact_fx.call()

	var side_tag: String = "[Ally]" if turn_manager.is_player_combatant(attacker) else "[Enemy]"
	var move_tag: String = "ULTIMATE SPECIAL (2.5x)" if was_special else ("fires at" if attacker.attack_type.to_lower() == "ranged" else "strikes")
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

	await get_tree().create_timer(_get_step_delay()).timeout
	if visual_controller and turn_manager and turn_manager.combat_active:
		visual_controller.reset_living_to_idle()

	Engine.time_scale = 1.0
	_hit_stop_active = false
	_is_animating_turn = false
	_ensure_valid_current_target()
	_refresh_target_indicator_arrow()
	_refresh_all_fighter_cards()
	_update_action_buttons()

	if is_auto_battle and turn_manager and turn_manager.combat_active:
		await get_tree().create_timer(0.12 if is_double_speed else 0.22).timeout
		_trigger_auto_step()

func _on_status_effect_triggered(combatant: CharacterStats, status_name: String, damage: int, skipped_turn: bool) -> void:
	if skipped_turn:
		_append_log("  [FREEZE] %s is frozen solid and skips their turn!" % combatant.character_name)
	else:
		_append_log("  [%s] %s suffers %d %s damage! (%d/%d HP)" % [
			status_name.to_upper(),
			combatant.character_name,
			damage,
			status_name,
			combatant.current_health,
			combatant.max_health
		])
	_refresh_all_fighter_cards()

func _on_combatant_defeated(combatant: CharacterStats, was_player_team: bool) -> void:
	var fallen_side: String = "Ally" if was_player_team else "Enemy"
	_append_log("  >> %s %s has fallen!" % [fallen_side, combatant.character_name])

	if not was_player_team:
		var hb: Control = _enemy_hitboxes.get(combatant, null) as Control
		if hb and is_instance_valid(hb):
			hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb.mouse_default_cursor_shape = Control.CURSOR_ARROW
		if combatant == current_target:
			# Hide arrow cleanly on death; fallback selects next alive enemy when ready
			if target_indicator_arrow:
				target_indicator_arrow.visible = false
			_ensure_valid_current_target()
			_refresh_target_indicator_arrow()

	_refresh_all_fighter_cards()

func _on_combat_ended(player_won: bool) -> void:
	Engine.time_scale = 1.0
	_hit_stop_active = false
	_hit_stop_start_msec = 0
	_is_animating_turn = false
	if turn_indicator_arrow:
		turn_indicator_arrow.visible = false
	if target_indicator_arrow:
		target_indicator_arrow.visible = false
	if referee_sprite:
		referee_sprite.set_referee_state(RefereeAnimator.RefereeState.CHEERING if player_won else RefereeAnimator.RefereeState.WAVING)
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

func _append_log(line: String) -> void:
	if log_label:
		log_label.text += line + "\n"
		var scroll: ScrollContainer = log_label.get_parent() as ScrollContainer
		if scroll and is_inside_tree():
			await get_tree().process_frame
			if is_instance_valid(scroll):
				scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
