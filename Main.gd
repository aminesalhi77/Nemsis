extends Node

# Notice the "Scenes/" added to the paths!
var base_scene = preload("res://Scenes/worldmap.tscn") 
var combat_scene = preload("res://Scenes/combat_scene.tscn") 

var current_scene = null

func _ready():
	# Start the game by loading the base
	go_to_base()

func go_to_base():
	if current_scene:
		current_scene.queue_free()
	
	current_scene = base_scene.instantiate()
	add_child(current_scene)

func go_to_combat():
	if current_scene:
		current_scene.queue_free()
		
	current_scene = combat_scene.instantiate()
	add_child(current_scene)
