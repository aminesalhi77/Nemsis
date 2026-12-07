extends Node
class_name CombatVisualController

const CombatAuraNodeScript = preload("res://Scripts/Managers/CombatAuraNode.gd")

@export var turn_manager: TurnManager
@export var player_animators: Array[CombatSpriteAnimator] = []
@export var enemy_animators: Array[CombatSpriteAnimator] = []

@export var player_animator: CombatSpriteAnimator
@export var enemy_animator: CombatSpriteAnimator

var speed_scale: float = 1.0
var _sprite_map: Dictionary = {} # CharacterStats -> CombatSpriteAnimator
var _aura_map: Dictionary = {}   # CharacterStats -> CombatAuraNode
var _fx_layer: Node2D = null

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
	_fx_layer.z_index = 250
	if get_parent():
		get_parent().add_child.call_deferred(_fx_layer)
	else:
		add_child(_fx_layer)

func set_combat_speed_scale(mult: float) -> void:
	speed_scale = clampf(mult, 0.5, 4.0)
	for anim in player_animators:
		if anim:
			anim.animation_speed = 8.0 * speed_scale
	for anim in enemy_animators:
		if anim:
			anim.animation_speed = 8.0 * speed_scale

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
	_aura_map.clear()
	if not tm:
		return

	for i in range(mini(tm.player_team.size(), player_animators.size())):
		if tm.player_team[i] and player_animators[i]:
			_attach_fighter_visuals(tm.player_team[i], player_animators[i])

	for i in range(mini(tm.enemy_team.size(), enemy_animators.size())):
		if tm.enemy_team[i] and enemy_animators[i]:
			_attach_fighter_visuals(tm.enemy_team[i], enemy_animators[i])

func _attach_fighter_visuals(fighter: CharacterStats, anim: CombatSpriteAnimator) -> void:
	_sprite_map[fighter] = anim
	var aura: CombatAuraNode = anim.get_node_or_null("AuraNode") as CombatAuraNode
	if not aura:
		aura = CombatAuraNodeScript.new()
		aura.name = "AuraNode"
		aura.show_behind_parent = true
		anim.add_child(aura)
	aura.rarity_color = CharacterStats.get_rarity_aura_color(fighter.rarity)
	aura.is_mana_full = fighter.can_use_special()
	aura.is_defeated = not fighter.is_alive()
	aura.is_active_turn = false
	_aura_map[fighter] = aura

func get_animator_for(combatant: CharacterStats) -> CombatSpriteAnimator:
	return _sprite_map.get(combatant, null) as CombatSpriteAnimator

func reset_living_to_idle() -> void:
	for combatant in _sprite_map.keys():
		var anim: CombatSpriteAnimator = _sprite_map[combatant] as CombatSpriteAnimator
		if not anim:
			continue
		if combatant is CharacterStats and (combatant as CharacterStats).is_alive():
			anim.play_animation("idle")
		else:
			anim.play_animation("defeat")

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
	var atk_anim: CombatSpriteAnimator = get_animator_for(attacker)
	var def_anim: CombatSpriteAnimator = get_animator_for(defender)

	if atk_anim:
		atk_anim.play_animation("attack")
		# Quick lunge tween toward center
		var base_x: float = atk_anim.position.x
		var dir: float = 26.0 if not atk_anim.flip_h else -26.0
		var dur: float = 0.12 / speed_scale
		var l_tw: Tween = atk_anim.create_tween()
		l_tw.tween_property(atk_anim, "position:x", base_x + dir, dur)
		l_tw.tween_property(atk_anim, "position:x", base_x, dur)

	if def_anim:
		if defender.is_alive():
			def_anim.play_animation("hurt")
		else:
			def_anim.play_animation("defeat")
		_spawn_floating_damage(def_anim.global_position, damage, elemental_mult, was_special)

func _spawn_floating_damage(world_pos: Vector2, damage: int, elemental_mult: float, was_special: bool) -> void:
	_ensure_fx_layer()
	if not _fx_layer or not is_instance_valid(_fx_layer):
		return

	var lbl := Label.new()
	var prefix: String = "SPECIAL! " if was_special else ""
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

	lbl.text = "%s-%d%s" % [prefix, damage, suffix]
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

func _on_combatant_defeated(combatant: CharacterStats, _was_player_team: bool) -> void:
	var anim: CombatSpriteAnimator = get_animator_for(combatant)
	if anim:
		anim.play_animation("defeat")
		anim.self_modulate = Color(0.45, 0.45, 0.5, 0.72)
	var aura: CombatAuraNode = _aura_map.get(combatant, null) as CombatAuraNode
	if aura:
		aura.is_defeated = true
		aura.is_active_turn = false

func _on_combat_ended(_player_won: bool) -> void:
	for fighter in _aura_map.keys():
		var aura: CombatAuraNode = _aura_map[fighter] as CombatAuraNode
		if aura:
			aura.is_active_turn = false
	reset_living_to_idle()
