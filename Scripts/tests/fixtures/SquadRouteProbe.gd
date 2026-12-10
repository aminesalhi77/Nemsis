extends "res://Main.gd"
## Loaded dynamically after autoload initialization, not a production router.
var launches: Array[Dictionary] = []

func _ready() -> void:
	pass

func _start_combat(replay_context: Dictionary = {}, player_squad: Array[Dictionary] = []) -> void:
	launches.append({"replay": replay_context.duplicate(true), "squad": player_squad.duplicate(true)})
