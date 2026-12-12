extends Node2D
## Isolated optional preview, never referenced by the playable world.
const Backdrop = preload("res://Scripts/World/FloatingSpaceBackdrop.gd")
const SELECTED: Texture2D = preload("res://Assets/Environment/Source/FloatingIslands/Fantasy_Space_Selected.png")

func _ready() -> void:
	var background := Backdrop.new()
	background.name = "FantasySpacePreviewBackdrop"
	background.field_size = Vector2(1920, 1080)
	background.atmosphere_texture = SELECTED
	background.extra_space_life = true
	add_child(background)
	var camera := Camera2D.new()
	camera.position = Vector2(960, 540)
	add_child(camera)
	camera.make_current()
