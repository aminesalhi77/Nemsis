extends Node2D
## Visual-only space layer, aligned to the island art by the caller.

const StarField = preload("res://Scripts/World/BlinkingStars.gd")
const EngineFX = preload("res://Scripts/World/SpaceshipEngineFX.gd")
const BACKGROUND: Texture2D = preload("res://Assets/Environment/FloatingIslands/Space_Background.png")
const SHIP: Texture2D = preload("res://Assets/Environment/FloatingIslands/Spaceship.png")

@export var field_size: Vector2 = Vector2(1920.0, 1080.0)
@export_range(0.0, 200.0, 1.0) var ship_speed: float = 28.0
@export_range(0.05, 1.0, 0.01) var ship_scale: float = 0.14

var _plate: Sprite2D
var _nebula: Sprite2D
var _ship: Node2D
var _ship_x: float = 0.0
var _elapsed: float = 0.0
var _travel_margin: float = 0.0

func _ready() -> void:
	# Top-left origin, matching the star field's own field coordinates.
	var plate := Sprite2D.new()
	_plate = plate
	plate.name = "SpacePlate"
	plate.texture = BACKGROUND
	plate.centered = false
	plate.scale = field_size * 1.3 / Vector2(BACKGROUND.get_size())
	plate.position = -field_size * 0.15
	plate.z_index = -3
	add_child(plate)
	# Reuse the same texture: a faint, independently drifting layer adds depth
	# without loading a second large image into texture memory.
	_nebula = Sprite2D.new()
	_nebula.name = "DriftingNebula"
	_nebula.texture = BACKGROUND
	_nebula.centered = false
	_nebula.scale = field_size * 1.5 / Vector2(BACKGROUND.get_size())
	_nebula.position = -field_size * 0.25
	_nebula.modulate = Color(0.65, 0.72, 1.0, 0.14)
	_nebula.z_index = -3
	add_child(_nebula)
	var stars := StarField.new()
	stars.name = "BlinkingStars"
	stars.field_size = field_size
	stars.star_count = 230
	stars.z_index = -2
	add_child(stars)
	# A sparser, faster field reads as nearer dust; both fields are procedural
	# and share the same bounded 24 fps redraw cadence.
	var near_stars := StarField.new()
	near_stars.name = "NearDriftingStars"
	near_stars.field_size = field_size
	near_stars.star_count = 60
	near_stars.random_seed = 48271
	near_stars.drift_multiplier = 2.2
	near_stars.z_index = -2
	add_child(near_stars)
	_ship = Node2D.new()
	_ship.name = "DistantSpaceship"
	_ship.z_index = -1
	add_child(_ship)
	var ship_sprite := Sprite2D.new()
	ship_sprite.name = "ShipSprite"
	ship_sprite.texture = SHIP
	ship_sprite.scale = Vector2.ONE * ship_scale
	_ship.add_child(ship_sprite)
	var engine := EngineFX.new()
	engine.name = "EngineFX"
	# Source was cropped with a 12px margin; engine flame sits behind nozzle.
	engine.position = Vector2((-float(SHIP.get_width()) * 0.5 + 12.0) * ship_scale, 0.0)
	engine.scale = Vector2.ONE * (ship_scale / 0.24)
	engine.z_index = -1
	_ship.add_child(engine)
	_travel_margin = float(SHIP.get_width()) * ship_scale * 0.5 + 55.0
	_ship_x = -_travel_margin
	_update_ship_position()

func _process(delta: float) -> void:
	if not _ship:
		return
	_elapsed += delta
	# Overscan keeps the image covering the entire field while it drifts.
	_plate.position = -field_size * 0.15 + Vector2(sin(_elapsed * 0.11) * field_size.x * 0.10, cos(_elapsed * 0.08) * field_size.y * 0.10)
	_nebula.position = -field_size * 0.25 + Vector2(cos(_elapsed * 0.17) * field_size.x * 0.16, sin(_elapsed * 0.13) * field_size.y * 0.16)
	var travel_span: float = field_size.x + 2.0 * _travel_margin
	if travel_span > 0.0:
		_ship_x = fposmod(_ship_x + _travel_margin + ship_speed * delta, travel_span) - _travel_margin
	_update_ship_position()

func _update_ship_position() -> void:
	_ship.position = Vector2(_ship_x, field_size.y * 0.30 + sin(_elapsed * 0.55) * 5.0)
