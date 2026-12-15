extends Node
class_name CombatVisualController

signal attack_environment_light(color: Color, world_position: Vector2, strength: float, diameter: float)
# Extra shake at contact for heavy landings (Terra Faultline Slam). CombatScene connects it to screen_shake.
signal heavy_impact_requested(intensity: float, duration: float)

## Presentation layer for a TurnManager. Owns choreography only: it never reads
## or writes combat rules, it replays what already happened.
##
## Timing comes from the art, not from constants: the animator tells us when the
## drawn contact pose is reached (`impact_reached`), and that is the moment the
## damage number, screen shake and hurt/death pose are shown.

const CombatAuraNodeScript = preload("res://Scripts/Managers/CombatAuraNode.gd")

const SIDE_PLAYER: String = "player"
const SIDE_ENEMY: String = "enemy"

@export var turn_manager: TurnManager
@export var player_animators: Array[CombatSpriteAnimator] = []
@export var enemy_animators: Array[CombatSpriteAnimator] = []

@export var player_animator: CombatSpriteAnimator
@export var enemy_animator: CombatSpriteAnimator

const ATTACK_PLAYBACK_MULTIPLIER: float = 0.85
# Terra Faultline Slam lands heavier: double the light hit shake (5.5), for 0.3 s.
const TERRA_LANDING_SHAKE_INTENSITY: float = 11.0
const TERRA_LANDING_SHAKE_DURATION: float = 0.3

var speed_scale: float = 1.0
var _sprite_map: Dictionary = {}   # CharacterStats -> CombatSpriteAnimator
var _root_map: Dictionary = {}     # CharacterStats -> Node2D (FighterSlotRoot)
var _home_map: Dictionary = {}     # CharacterStats -> Vector2 (home local position)
var _aura_map: Dictionary = {}     # CharacterStats -> CombatAuraNode
var _side_map: Dictionary = {}     # CharacterStats -> "player"/"enemy"
var _portrait_map: Dictionary = {} # CharacterStats -> AtlasTexture (idle frame 0)
var _fx_layer: Node2D = null
var attack_vfx_layer: Node2D = null
var selected_moves: Dictionary = {}

static func load_mutant_sheet_set(fighter: CharacterStats) -> Dictionary:
	return MutantVisuals.definition(MutantVisuals.resolve(fighter.mutant_id, fighter.sheet_prefix, fighter.character_name))

# When true, CombatScene drives attack choreography explicitly via play_attack_sequence().
var manual_attack_choreography: bool = false

func _ready() -> void:
	if player_animators.is_empty() and player_animator:
		player_animators = [player_animator]
	if enemy_animators.is_empty() and enemy_animator:
		enemy_animators = [enemy_animator]

	_ensure_fx_layer()
	if turn_manager:
		bind_turn_manager(turn_manager)

func _ensure_fx_layer() -> void:
	if _fx_layer and is_instance_valid(_fx_layer):
		return
	_fx_layer = Node2D.new()
	_fx_layer.name = "FloatingDamageLayer"
	_fx_layer.z_index = 25
	if get_parent():
		get_parent().add_child.call_deferred(_fx_layer)
	else:
		add_child(_fx_layer)

func set_combat_speed_scale(mult: float) -> void:
	speed_scale = clampf(mult, 0.5, 4.0)
	for anim in player_animators:
		if anim:
			anim.set_animation_speed(10.0 * speed_scale)
	for anim in enemy_animators:
		if anim:
			anim.set_animation_speed(10.0 * speed_scale)

func bind_teams(
	tm: TurnManager,
	p_animators: Array[CombatSpriteAnimator],
	e_animators: Array[CombatSpriteAnimator]
) -> void:
	player_animators = p_animators
	enemy_animators = e_animators
	_ensure_fx_layer()
	_rebuild_sprite_map(tm)
	bind_turn_manager(tm)

func bind_turn_manager(tm: TurnManager) -> void:
	turn_manager = tm
	if not turn_manager:
		return

	_rebuild_sprite_map(turn_manager)

	if not turn_manager.turn_ready.is_connected(_on_turn_ready):
		turn_manager.turn_ready.connect(_on_turn_ready)
	if not turn_manager.mana_changed.is_connected(_on_mana_changed):
		turn_manager.mana_changed.connect(_on_mana_changed)
	if not turn_manager.attack_performed.is_connected(_on_attack_performed):
		turn_manager.attack_performed.connect(_on_attack_performed)
	if not turn_manager.combatant_defeated.is_connected(_on_combatant_defeated):
		turn_manager.combatant_defeated.connect(_on_combatant_defeated)
	if not turn_manager.combat_ended.is_connected(_on_combat_ended):
		turn_manager.combat_ended.connect(_on_combat_ended)

func _rebuild_sprite_map(tm: TurnManager) -> void:
	_sprite_map.clear()
	_root_map.clear()
	_home_map.clear()
	_aura_map.clear()
	_side_map.clear()
	_portrait_map.clear()
	if not tm:
		return

	for i in range(mini(tm.player_team.size(), player_animators.size())):
		if tm.player_team[i] and player_animators[i]:
			_attach_fighter_visuals(tm.player_team[i], player_animators[i], SIDE_PLAYER)

	for i in range(mini(tm.enemy_team.size(), enemy_animators.size())):
		if tm.enemy_team[i] and enemy_animators[i]:
			_attach_fighter_visuals(tm.enemy_team[i], enemy_animators[i], SIDE_ENEMY)

func _attach_fighter_visuals(fighter: CharacterStats, anim: CombatSpriteAnimator, side: String) -> void:
	_sprite_map[fighter] = anim
	_side_map[fighter] = side

	var sheets: Dictionary = load_mutant_sheet_set(fighter)
	anim.sheet_prefix = str(sheets["prefix"])
	anim.configure_rig(str(sheets["rig"]), str(sheets["motion"]))
	anim.set_animation_speed(10.0 * speed_scale)
	anim.attack_speed_multiplier = ATTACK_PLAYBACK_MULTIPLIER
	anim.modulate = Color.WHITE
	anim.self_modulate = Color.WHITE

	# Resolve the FighterSlotRoot wrapper so the animator itself stays at (0,0).
	var parent_2d: Node2D = anim.get_parent() as Node2D
	var slot_root: Node2D = anim
	if parent_2d and parent_2d.name.begins_with("FighterSlotRoot"):
		slot_root = parent_2d
		anim.position = Vector2.ZERO
	_root_map[fighter] = slot_root
	_home_map[fighter] = slot_root.position

	var aura: CombatAuraNode = slot_root.get_node_or_null("AuraNode") as CombatAuraNode
	if not aura:
		aura = CombatAuraNodeScript.new()
		aura.name = "AuraNode"
		aura.show_behind_parent = true
		slot_root.add_child(aura)
	aura.rarity_color = CharacterStats.get_rarity_aura_color(fighter.rarity)
	aura.is_mana_full = fighter.can_use_special()
	aura.is_defeated = not fighter.is_alive()
	aura.is_active_turn = false
	_aura_map[fighter] = aura

	var idle_tex: Texture2D = sheets.get("idle") as Texture2D
	if idle_tex:
		_portrait_map[fighter] = _make_portrait(idle_tex, str(sheets.get("prefix", "")))

## Static portrait is cropped from the full keyed master, never a sheet cell.
static func _make_portrait(_master: Texture2D = null, _prefix: String = "") -> AtlasTexture:
	return MutantVisuals.portrait(_prefix)

func get_portrait_for(combatant: CharacterStats) -> AtlasTexture:
	return _portrait_map.get(combatant, null) as AtlasTexture

func get_animator_for(combatant: CharacterStats) -> CombatSpriteAnimator:
	return _sprite_map.get(combatant, null) as CombatSpriteAnimator

func get_slot_root_for(combatant: CharacterStats) -> Node2D:
	return _root_map.get(combatant, null) as Node2D

func is_enemy_combatant(combatant: CharacterStats) -> bool:
	return str(_side_map.get(combatant, SIDE_PLAYER)) == SIDE_ENEMY

func reset_living_to_idle() -> void:
	for combatant in _sprite_map.keys():
		var anim: CombatSpriteAnimator = _sprite_map[combatant] as CombatSpriteAnimator
		var slot_root: Node2D = _root_map.get(combatant, null) as Node2D
		if slot_root and _home_map.has(combatant):
			slot_root.position = _home_map[combatant]
		if anim:
			if slot_root and slot_root != anim:
				anim.position = Vector2.ZERO
			if combatant is CharacterStats and (combatant as CharacterStats).is_alive():
				anim.play_animation(CombatSpriteAnimator.STATE_IDLE)
			elif anim.current_state != CombatSpriteAnimator.STATE_DIE:
				anim.play_animation(CombatSpriteAnimator.STATE_DIE)

func _on_turn_ready(active_combatant: CharacterStats, _is_player: bool) -> void:
	for fighter in _aura_map.keys():
		var aura: CombatAuraNode = _aura_map[fighter] as CombatAuraNode
		if aura:
			aura.is_active_turn = (fighter == active_combatant)
			aura.is_mana_full = (fighter as CharacterStats).can_use_special()

func _on_mana_changed(combatant: CharacterStats, _new_mana: int) -> void:
	var aura: CombatAuraNode = _aura_map.get(combatant, null) as CombatAuraNode
	if aura:
		aura.is_mana_full = combatant.can_use_special()

func _on_attack_performed(
	attacker: CharacterStats,
	defender: CharacterStats,
	damage: int,
	elemental_mult: float = 1.0,
	was_special: bool = false
) -> void:
	if manual_attack_choreography:
		return
	play_attack_sequence(attacker, defender, damage, elemental_mult, was_special)

func select_gene_move(fighter: CharacterStats, move_id: String) -> bool:
	for move in MutantMoves.for_fighter(fighter):
		if str(move["id"]) == move_id:
			selected_moves[fighter] = move_id
			return true
	return false

func current_gene_move(fighter: CharacterStats) -> Dictionary:
	return MutantMoves.find(fighter, str(selected_moves.get(fighter, "")))

# --- attack choreography ------------------------------------------------------

## Awaitable. Impact visuals fire on the drawn contact frame of the attack sheet,
## not on a hardcoded delay.
func play_attack_sequence(
	attacker: CharacterStats,
	defender: CharacterStats,
	damage: int,
	elemental_mult: float = 1.0,
	was_special: bool = false,
	impact_callback: Callable = Callable()
) -> void:
	var atk_anim: CombatSpriteAnimator = get_animator_for(attacker)
	var def_anim: CombatSpriteAnimator = get_animator_for(defender)
	var atk_root: Node2D = get_slot_root_for(attacker)

	if atk_anim == null:
		_apply_impact_visuals(defender, def_anim, damage, elemental_mult, was_special, attacker.element if attacker else CharacterStats.Element.NEUTRAL, true)
		if impact_callback.is_valid():
			await impact_callback.call()
		return

	var move: Dictionary = current_gene_move(attacker)
	var motion_key: String = str(move.get("animation", ""))
	# Only Terra's own attack_terra gets the heavier landing. Other sheets share the motion name with their own clips.
	if atk_anim.sheet_prefix == "Terra" and motion_key == "attack_terra":
		var hit_callback: Callable = impact_callback
		impact_callback = func() -> void:
			heavy_impact_requested.emit(TERRA_LANDING_SHAKE_INTENSITY, TERRA_LANDING_SHAKE_DURATION)
			if hit_callback.is_valid():
				await hit_callback.call()
	if not move.is_empty() and not motion_key.is_empty() and def_anim != null and atk_anim.has_state(motion_key):
		await _play_gene_choreography(attacker, defender, damage, elemental_mult, was_special, atk_anim, def_anim, atk_root, move, impact_callback)
		return

	var atk_type: String = attacker.attack_type if attacker and not attacker.attack_type.is_empty() else CharacterStats.resolve_attack_type_for_family(attacker.family if attacker else "")
	var is_ranged: bool = atk_type.to_lower() == "ranged"
	var home_pos: Vector2 = _home_map.get(attacker, atk_root.position if atk_root else Vector2.ZERO)

	if atk_root:
		atk_root.position = home_pos
	if atk_root and atk_root != atk_anim:
		atk_anim.position = Vector2.ZERO

	var impact_time: float = atk_anim.get_impact_time()
	atk_anim.play_animation(CombatSpriteAnimator.STATE_ATTACK)
	AudioManager.play_combat_attack(was_special)

	if is_ranged:
		await _play_ranged_choreography(attacker, defender, damage, elemental_mult, was_special, atk_anim, def_anim, impact_time, impact_callback)
	else:
		await _play_melee_choreography(attacker, defender, damage, elemental_mult, was_special, atk_anim, atk_root, def_anim, impact_time, home_pos, impact_callback)

func _play_gene_choreography(
	attacker: CharacterStats, defender: CharacterStats, damage: int,
	elemental_mult: float, was_special: bool, source: CombatSpriteAnimator,
	target_anim: CombatSpriteAnimator, root_slot: Node2D, move: Dictionary,
	impact_callback: Callable
) -> void:
	var director := AttackDirector.new()
	if is_instance_valid(attack_vfx_layer):
		attack_vfx_layer.add_child(director)
	else:
		add_child(director)
	director.environment_light_sampled.connect(_relay_environment_light)
	var target_point: Vector2 = MoveChoreography.aim_point(source, target_anim, str(move["animation"]))
	if not director.start(source, root_slot if root_slot else source, target_point, str(move["animation"]), target_anim.global_position):
		director.queue_free()
		_apply_impact_visuals(defender, target_anim, damage, elemental_mult, was_special, attacker.element, false)
		if impact_callback.is_valid():
			await impact_callback.call()
		return
	if is_instance_valid(attack_vfx_layer):
		director.effect.z_as_relative = false
		director.effect.z_index = 5
		if is_instance_valid(director.afterimage):
			director.afterimage.z_as_relative = false
			director.afterimage.z_index = 5
		if is_instance_valid(director.weapon_trail):
			director.weapon_trail.z_as_relative = false
			director.weapon_trail.z_index = 5
	AudioManager.play_combat_attack(was_special)
	await director.wait_for_contact()
	# Commit exactly once even if an animation fails to report its contact frame.
	_apply_impact_visuals(defender, target_anim, damage, elemental_mult, was_special, attacker.element, false)
	if impact_callback.is_valid():
		await impact_callback.call()
	await director.wait_for_completion()
	attack_environment_light.emit(Color.WHITE, Vector2.ZERO, 0.0, 0.0)
	director.queue_free()

func _relay_environment_light(color: Color, world_position: Vector2, strength: float, diameter: float) -> void:
	attack_environment_light.emit(color, world_position, strength, diameter)

func _play_melee_choreography(
	attacker: CharacterStats,
	defender: CharacterStats,
	damage: int,
	elemental_mult: float,
	was_special: bool,
	atk_anim: CombatSpriteAnimator,
	atk_root: Node2D,
	def_anim: CombatSpriteAnimator,
	impact_time: float,
	home_pos: Vector2,
	impact_callback: Callable
) -> void:
	# The lunge takes exactly as long as the wind-up, so the body arrives on the
	# same frame the drawn pose connects.
	var lunge_vec: Vector2 = Vector2(120.0, 0.0)
	if atk_root and is_instance_valid(atk_root):
		if def_anim and is_instance_valid(def_anim):
			var delta_world: Vector2 = def_anim.global_position - atk_root.global_position
			# Preserve the attacker's floor row while approaching the target; use
			# visual height as an approximate stand-off, rather than a 120px cap.
			var stand_off: float = maxf(24.0, def_anim.get_world_visual_height() * 0.32)
			var world_step := Vector2(signf(delta_world.x) * maxf(0.0, absf(delta_world.x) - stand_off), 0.0)
			var parent_2d := atk_root.get_parent() as Node2D
			lunge_vec = parent_2d.global_transform.basis_xform_inv(world_step) if parent_2d else world_step
		elif atk_anim.flip_h:
			lunge_vec = Vector2(-120.0, 0.0)

		var in_tw: Tween = atk_root.create_tween()
		in_tw.tween_property(atk_root, "position", home_pos + lunge_vec, impact_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await in_tw.finished

	await atk_anim.wait_for_impact(float(impact_time) + 1.0)
	_apply_impact_visuals(defender, def_anim, damage, elemental_mult, was_special, attacker.element, false)
	if impact_callback.is_valid():
		await impact_callback.call()

	# Let the attack sheet finish before retreating.
	await atk_anim.wait_for_state_end(CombatSpriteAnimator.STATE_ATTACK, 2.0)

	if atk_root and is_instance_valid(atk_root):
		var out_dur: float = 0.22 / (speed_scale * ATTACK_PLAYBACK_MULTIPLIER)
		var out_tw: Tween = atk_root.create_tween()
		out_tw.tween_property(atk_root, "position", home_pos, out_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		await out_tw.finished

	if is_instance_valid(atk_anim) and attacker.is_alive():
		atk_anim.play_animation(CombatSpriteAnimator.STATE_IDLE)

func _play_ranged_choreography(
	attacker: CharacterStats,
	defender: CharacterStats,
	damage: int,
	elemental_mult: float,
	was_special: bool,
	atk_anim: CombatSpriteAnimator,
	def_anim: CombatSpriteAnimator,
	impact_time: float,
	impact_callback: Callable
) -> void:
	# Projectile leaves on the contact frame of the casting pose.
	await atk_anim.wait_for_impact(float(impact_time) + 1.0)

	var start_world: Vector2 = atk_anim.global_position if (atk_anim and is_instance_valid(atk_anim)) else Vector2(400.0, 360.0)
	var end_world: Vector2 = def_anim.global_position if (def_anim and is_instance_valid(def_anim)) else Vector2(760.0, 360.0)
	var muzzle_offset: Vector2 = Vector2(36.0 if (not atk_anim or not atk_anim.flip_h) else -36.0, -58.0)
	await _fire_ranged_projectile(start_world + muzzle_offset, end_world + Vector2(0.0, -54.0), attacker.element, was_special)

	_apply_impact_visuals(defender, def_anim, damage, elemental_mult, was_special, attacker.element, true)
	if impact_callback.is_valid():
		await impact_callback.call()

	await atk_anim.wait_for_state_end(CombatSpriteAnimator.STATE_ATTACK, 2.0)
	if is_instance_valid(atk_anim) and attacker.is_alive():
		atk_anim.play_animation(CombatSpriteAnimator.STATE_IDLE)

## Signature non-combat flourish. Returns when the animation ends.
func play_flex(combatant: CharacterStats) -> void:
	var anim: CombatSpriteAnimator = get_animator_for(combatant)
	if anim == null or not anim.has_state(CombatSpriteAnimator.STATE_FLEX):
		return
	if not combatant.is_alive():
		return
	anim.play_animation(CombatSpriteAnimator.STATE_FLEX)
	AudioManager.play_sfx("roar")
	# Stomp the ground while the pose plays (visual only, harmless if it ends early).
	var root: Node2D = get_slot_root_for(combatant)
	if root and is_instance_valid(root):
		var home: Vector2 = _home_map.get(combatant, root.position)
		var stomp := create_tween()
		stomp.tween_property(root, "position", home + Vector2(0.0, 12.0), 0.10).set_ease(Tween.EASE_OUT)
		stomp.tween_property(root, "position", home, 0.14).set_ease(Tween.EASE_IN)
		stomp.tween_interval(0.18)
		stomp.tween_property(root, "position", home + Vector2(0.0, 7.0), 0.08)
		stomp.tween_property(root, "position", home, 0.12)
	await anim.wait_for_state_end(CombatSpriteAnimator.STATE_FLEX, 3.0)

func has_flex(combatant: CharacterStats) -> bool:
	var anim: CombatSpriteAnimator = get_animator_for(combatant)
	return anim != null and anim.has_state(CombatSpriteAnimator.STATE_FLEX)

func _apply_impact_visuals(
	defender: CharacterStats,
	def_anim: CombatSpriteAnimator,
	damage: int,
	elemental_mult: float,
	was_special: bool,
	elem: CharacterStats.Element,
	spawn_burst: bool
) -> void:
	if not def_anim or not is_instance_valid(def_anim):
		return
	if defender and defender.is_alive():
		def_anim.play_animation(CombatSpriteAnimator.STATE_HURT)
		AudioManager.play_sfx("hurt")
	else:
		def_anim.play_animation(CombatSpriteAnimator.STATE_DIE)
		AudioManager.play_sfx("roar")
	if spawn_burst or was_special:
		_spawn_impact_burst(def_anim.global_position + Vector2(0.0, -54.0), _get_projectile_color(elem), was_special)
	_spawn_floating_damage(def_anim.global_position + Vector2(0.0, -40.0), damage, elemental_mult, was_special)

func _get_projectile_color(elem: CharacterStats.Element) -> Color:
	match elem:
		CharacterStats.Element.FIRE: return Color("ff5522")
		CharacterStats.Element.WATER: return Color("29b6ff")
		CharacterStats.Element.EARTH: return Color("55d65a")
		CharacterStats.Element.AETHER: return Color("ffe066")
		CharacterStats.Element.UMBRA: return Color("b266ff")
		CharacterStats.Element.MECHA: return Color("5ce1e6")
		CharacterStats.Element.PRISM: return Color("ff66cc")
		_: return Color("93c5fd")

func _create_orb_texture(col: Color, size_px: int = 36) -> GradientTexture2D:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color.WHITE,
		col.lightened(0.25),
		Color(col.r, col.g, col.b, 0.45),
		Color(col.r, col.g, col.b, 0.0)
	])
	grad.offsets = PackedFloat32Array([0.0, 0.30, 0.68, 1.0])
	var gtex := GradientTexture2D.new()
	gtex.width = size_px
	gtex.height = size_px
	gtex.fill = GradientTexture2D.FILL_RADIAL
	gtex.fill_from = Vector2(0.5, 0.5)
	gtex.fill_to = Vector2(0.5, 0.0)
	gtex.gradient = grad
	return gtex

func _fire_ranged_projectile(start_pos: Vector2, end_pos: Vector2, elem: CharacterStats.Element, is_special: bool) -> void:
	_ensure_fx_layer()
	if not _fx_layer or not is_instance_valid(_fx_layer):
		return

	var col: Color = _get_projectile_color(elem)
	var proj := Node2D.new()
	proj.name = "ElementalProjectile"
	proj.global_position = start_pos
	proj.rotation = (end_pos - start_pos).angle()
	_fx_layer.add_child(proj)

	var glow := Sprite2D.new()
	glow.texture = _create_orb_texture(col, 48 if is_special else 34)
	glow.scale = Vector2(1.55, 0.92) if is_special else Vector2(1.25, 0.80)
	proj.add_child(glow)

	var core := Polygon2D.new()
	var s: float = 1.35 if is_special else 1.0
	core.polygon = PackedVector2Array([
		Vector2(-14.0 * s, 0.0),
		Vector2(-2.0 * s, -6.5 * s),
		Vector2(15.0 * s, 0.0),
		Vector2(-2.0 * s, 6.5 * s)
	])
	core.color = Color.WHITE.lerp(col, 0.25)
	proj.add_child(core)

	var dist: float = start_pos.distance_to(end_pos)
	var flight_dur: float = clampf(dist / 1650.0, 0.14, 0.28) / (speed_scale * ATTACK_PLAYBACK_MULTIPLIER)
	var tw: Tween = proj.create_tween()
	tw.tween_property(proj, "global_position", end_pos, flight_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished

	if is_instance_valid(proj):
		proj.queue_free()

func _spawn_impact_burst(world_pos: Vector2, col: Color, is_special: bool) -> void:
	_ensure_fx_layer()
	if not _fx_layer or not is_instance_valid(_fx_layer):
		return

	var burst := Sprite2D.new()
	burst.texture = _create_orb_texture(col, 64)
	burst.global_position = world_pos
	burst.scale = Vector2(0.35, 0.35)
	_fx_layer.add_child(burst)

	var max_s: float = 2.1 if is_special else 1.45
	var dur: float = 0.22 / speed_scale
	var tw: Tween = burst.create_tween().set_parallel(true)
	tw.tween_property(burst, "scale", Vector2(max_s, max_s), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(burst, "modulate:a", 0.0, dur)
	tw.chain().tween_callback(burst.queue_free)

func _spawn_floating_damage(world_pos: Vector2, damage: int, elemental_mult: float, was_special: bool) -> void:
	if SettingsManager and not SettingsManager.show_damage_numbers:
		return
	_ensure_fx_layer()
	if not _fx_layer or not is_instance_valid(_fx_layer):
		return

	var lbl := Label.new()
	var suffix: String = ""
	var col := Color("ff6b6b")

	if was_special:
		col = Color("63f2ff")
	if elemental_mult > 1.05:
		suffix = " (1.5x!)"
		col = Color("ffd86b")
	elif elemental_mult < 0.95:
		suffix = " (0.5x)"
		col = Color("a8b6cc")

	lbl.text = "-%d%s" % [damage, suffix]
	lbl.position = world_pos + Vector2(-55.0, -78.0)
	lbl.add_theme_font_size_override("font_size", 24 if was_special else 20)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	lbl.add_theme_constant_override("shadow_offset_x", 2)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	_fx_layer.add_child(lbl)

	var dur: float = 0.85 / speed_scale
	var tw: Tween = lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 62.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, dur).set_delay(dur * 0.25)
	tw.chain().tween_callback(lbl.queue_free)

## Called by CombatScene only when the presentation queue is allowed to show a
## defeat (i.e. after the killing blow has visibly landed).
func present_defeat(combatant: CharacterStats) -> void:
	var anim: CombatSpriteAnimator = get_animator_for(combatant)
	if anim:
		if anim.current_state != CombatSpriteAnimator.STATE_DIE:
			anim.play_animation(CombatSpriteAnimator.STATE_DIE)
	var aura: CombatAuraNode = _aura_map.get(combatant, null) as CombatAuraNode
	if aura:
		aura.is_defeated = true
		aura.is_active_turn = false

## Presentation-only barrier: don't cover the final breakup with the result card.
## Uses one real-time safety deadline, not a separate timeout per defeated slot.
func wait_for_defeat_presentations(max_wait: float = 6.0) -> void:
	var started: int = Time.get_ticks_msec()
	while is_inside_tree():
		var unfinished: bool = false
		for value in _sprite_map.values():
			var anim: CombatSpriteAnimator = value as CombatSpriteAnimator
			if is_instance_valid(anim) and anim.current_state == CombatSpriteAnimator.STATE_DIE and anim.rig != null and not anim.rig.finished:
				unfinished = true
				break
		if not unfinished or Time.get_ticks_msec() - started >= int(max_wait * 1000):
			return
		await get_tree().process_frame

func _on_combatant_defeated(combatant: CharacterStats, _was_player_team: bool) -> void:
	present_defeat(combatant)

## Defeat pose is idempotent, so this is safe to call from both the signal and the
## deferred presentation queue.
func _on_combat_end_presentation(_player_won: bool) -> void:
	pass

func _on_combat_ended(_player_won: bool) -> void:
	for fighter in _aura_map.keys():
		var aura: CombatAuraNode = _aura_map[fighter] as CombatAuraNode
		if aura:
			aura.is_active_turn = false
	reset_living_to_idle()
