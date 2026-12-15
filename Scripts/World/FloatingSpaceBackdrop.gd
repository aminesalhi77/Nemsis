extends Node2D
## Visual-only space layer, aligned to the island art by the caller.

const StarField = preload("res://Scripts/World/BlinkingStars.gd")
const EngineFX = preload("res://Scripts/World/SpaceshipEngineFX.gd")
const FantasyLife = preload("res://Scripts/World/FantasySpaceLife.gd")
const BACKGROUND: Texture2D = preload("res://Assets/Environment/FloatingIslands/Space_Background.png")
const SHIP: Texture2D = preload("res://Assets/Environment/FloatingIslands/Spaceship.png")

@export var field_size: Vector2 = Vector2(1920.0, 1080.0)
# Optional isolated preview overrides. Defaults preserve the live world.
@export var atmosphere_texture: Texture2D
@export var extra_space_life: bool = false
# Live island enables this; isolated art previews need not load native code.
@export var require_native_stardust: bool = false
@export_range(0.0, 200.0, 1.0) var ship_speed: float = 28.0
@export_range(0.05, 1.0, 0.01) var ship_scale: float = 0.09

var _plate: Sprite2D
var _nebula: Sprite2D
var _ship: Node2D
var _ships: Array[Node2D] = []
var _ship_speeds: Array[float] = []
var _ship_lanes: Array[float] = []
var _ship_phases: Array[float] = []
var _ship_positions: Array[float] = []
var _elapsed: float = 0.0

func _ready() -> void:
	# Top-left origin, matching the star field's own field coordinates.
	var plate_texture: Texture2D = atmosphere_texture if atmosphere_texture else BACKGROUND
	var plate := Sprite2D.new()
	_plate = plate
	plate.name = "SpacePlate"
	plate.texture = plate_texture
	plate.centered = false
	plate.scale = field_size * 1.3 / Vector2(plate_texture.get_size())
	plate.position = -field_size * 0.15
	plate.z_index = -3
	add_child(plate)
	# Reuse the same texture: a faint, independently drifting layer adds depth
	# without loading a second large image into texture memory.
	_nebula = Sprite2D.new()
	_nebula.name = "DriftingNebula"
	_nebula.texture = plate_texture
	_nebula.centered = false
	_nebula.scale = field_size * 1.5 / Vector2(plate_texture.get_size())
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
	if require_native_stardust:
		# The live field owns its simulation and drawing in native code.
		var dust: Node2D = ClassDB.instantiate("NemsisIslandStardust") as Node2D
		if dust:
			dust.name = "LibraryStardust"
			dust.set("field_size", field_size)
			dust.z_index = -2
			add_child(dust)
		else:
			if SaveManager:
				SaveManager._island_transition_in_progress = true
			push_error("Native island stardust could not be instantiated; saving paused.")
			call_deferred("_native_stardust_failed")
	else:
		# Isolated art previews retain the original GDScript study.
		var dust: Control = preload("res://Scripts/UI/VFXAmbientStudy.gd").new()
		dust.name = "LibraryStardust"
		dust.set("style", 1)
		dust.set("loop_animation", true)
		dust.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dust.modulate.a = 0.18
		dust.size = field_size
		dust.z_index = -2
		add_child(dust)
	if extra_space_life:
		var life := FantasyLife.new()
		life.name = "FantasySpaceLife"
		life.field_size = field_size
		life.z_index = -2
		add_child(life)
	# Fixed fleet, with separate animated flame and deterministic starting phase.
	_add_ship("DistantSpaceship", 1.0, 1.0, 0.25, 0.18)
	_add_ship("DistantSpaceship2", 0.78, 0.70, 0.42, 0.46)
	_add_ship("DistantSpaceship3", 0.62, 1.25, 0.70, 0.75)

func _native_stardust_failed() -> void:
	OS.alert("Native island stardust could not be initialized. Saving has been paused. Rebuild the matching library and restart Godot.", "Native game library required")
	get_tree().quit(1)

func _add_ship(node_name: String, scale_factor: float, speed_factor: float, lane: float, phase: float) -> void:
	var size: float = ship_scale * scale_factor
	var vessel := Node2D.new()
	vessel.name = node_name
	vessel.z_index = -1
	add_child(vessel)
	var ship_sprite := Sprite2D.new()
	ship_sprite.name = "ShipSprite"
	ship_sprite.texture = SHIP
	ship_sprite.scale = Vector2.ONE * size
	vessel.add_child(ship_sprite)
	var engine := EngineFX.new()
	engine.name = "EngineFX"
	# Keep the nozzle offset and the separate flame scaled with the hull.
	engine.position = Vector2((-float(SHIP.get_width()) * 0.5 + 12.0) * size, 0.0)
	engine.scale = Vector2.ONE * (size / 0.24)
	engine.z_index = -1
	vessel.add_child(engine)
	_ships.append(vessel)
	_ship_speeds.append(ship_speed * speed_factor)
	_ship_lanes.append(lane)
	_ship_phases.append(phase * TAU)
	# Ships wrap outside the whole background field, itself extending past the
	# map bounds, so neither hull nor flame crosses a visible edge at wrap.
	var margin: float = float(SHIP.get_width()) * ship_scale * 0.5 + 55.0
	_ship_positions.append(lerpf(-margin, field_size.x + margin, phase))
	if _ship == null:
		_ship = vessel
	_update_ship_position(_ships.size() - 1)

func _process(delta: float) -> void:
	if not _ship:
		return
	_elapsed += delta
	# Overscan keeps the image covering the entire field while it drifts.
	_plate.position = -field_size * 0.15 + Vector2(sin(_elapsed * 0.11) * field_size.x * 0.10, cos(_elapsed * 0.08) * field_size.y * 0.10)
	_nebula.position = -field_size * 0.25 + Vector2(cos(_elapsed * 0.17) * field_size.x * 0.16, sin(_elapsed * 0.13) * field_size.y * 0.16)
	var margin: float = float(SHIP.get_width()) * ship_scale * 0.5 + 55.0
	var travel_span: float = field_size.x + 2.0 * margin
	if travel_span > 0.0:
		for i in range(_ships.size()):
			_ship_positions[i] = fposmod(_ship_positions[i] + margin + _ship_speeds[i] * delta, travel_span) - margin
			_update_ship_position(i)

func _update_ship_position(index: int) -> void:
	_ships[index].position = Vector2(_ship_positions[index], field_size.y * _ship_lanes[index] + sin(_elapsed * 0.55 + _ship_phases[index]) * 5.0)
