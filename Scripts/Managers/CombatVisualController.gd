extends Node
class_name CombatVisualController

@export var turn_manager: TurnManager
@export var player_animators: Array[CombatSpriteAnimator] = []
@export var enemy_animators: Array[CombatSpriteAnimator] = []

# Backwards-compatible single references if set in older scenes
@export var player_animator: CombatSpriteAnimator
@export var enemy_animator: CombatSpriteAnimator

var _sprite_map: Dictionary = {} # CharacterStats -> CombatSpriteAnimator

func _ready() -> void:
	if player_animators.is_empty() and player_animator:
		player_animators = [player_animator]
	if enemy_animators.is_empty() and enemy_animator:
		enemy_animators = [enemy_animator]

	if turn_manager:
		bind_turn_manager(turn_manager)

func bind_teams(
	tm: TurnManager,
	p_animators: Array[CombatSpriteAnimator],
	e_animators: Array[CombatSpriteAnimator]
) -> void:
	player_animators = p_animators
	enemy_animators = e_animators
	_rebuild_sprite_map(tm)
	bind_turn_manager(tm)

func bind_turn_manager(tm: TurnManager) -> void:
	turn_manager = tm
	if not turn_manager:
		return

	_rebuild_sprite_map(turn_manager)

	if not turn_manager.attack_performed.is_connected(_on_attack_performed):
		turn_manager.attack_performed.connect(_on_attack_performed)
	if not turn_manager.combatant_defeated.is_connected(_on_combatant_defeated):
		turn_manager.combatant_defeated.connect(_on_combatant_defeated)
	if not turn_manager.combat_ended.is_connected(_on_combat_ended):
		turn_manager.combat_ended.connect(_on_combat_ended)

func _rebuild_sprite_map(tm: TurnManager) -> void:
	_sprite_map.clear()
	if not tm:
		return

	for i in range(mini(tm.player_team.size(), player_animators.size())):
		if tm.player_team[i] and player_animators[i]:
			_sprite_map[tm.player_team[i]] = player_animators[i]

	for i in range(mini(tm.enemy_team.size(), enemy_animators.size())):
		if tm.enemy_team[i] and enemy_animators[i]:
			_sprite_map[tm.enemy_team[i]] = enemy_animators[i]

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

func _on_attack_performed(attacker: CharacterStats, defender: CharacterStats, _damage: int) -> void:
	var atk_anim: CombatSpriteAnimator = get_animator_for(attacker)
	var def_anim: CombatSpriteAnimator = get_animator_for(defender)

	if atk_anim:
		atk_anim.play_animation("attack")
	if def_anim:
		if defender.is_alive():
			def_anim.play_animation("hurt")
		else:
			def_anim.play_animation("defeat")

func _on_combatant_defeated(combatant: CharacterStats, _was_player_team: bool) -> void:
	var anim: CombatSpriteAnimator = get_animator_for(combatant)
	if anim:
		anim.play_animation("defeat")
		anim.self_modulate = Color(0.45, 0.45, 0.5, 0.72)

func _on_combat_ended(_player_won: bool) -> void:
	reset_living_to_idle()
