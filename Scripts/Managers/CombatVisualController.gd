extends Node
class_name CombatVisualController

@export var turn_manager: TurnManager
@export var player_animator: CombatSpriteAnimator
@export var enemy_animator: CombatSpriteAnimator

func _ready() -> void:
	if turn_manager:
		turn_manager.attack_performed.connect(_on_attack_performed)
		turn_manager.combat_ended.connect(_on_combat_ended)

func _on_attack_performed(attacker: CharacterStats, _defender: CharacterStats, _damage: int) -> void:
	if turn_manager.player_stats and attacker == turn_manager.player_stats:
		if player_animator:
			player_animator.play_animation("attack")
		if enemy_animator:
			enemy_animator.play_animation("hurt")
	else:
		if enemy_animator:
			enemy_animator.play_animation("attack")
		if player_animator:
			player_animator.play_animation("hurt")

func _on_combat_ended(player_won: bool) -> void:
	if player_won:
		if enemy_animator:
			enemy_animator.play_animation("defeat")
		if player_animator:
			player_animator.play_animation("idle")
	else:
		if player_animator:
			player_animator.play_animation("defeat")
		if enemy_animator:
			enemy_animator.play_animation("idle")
