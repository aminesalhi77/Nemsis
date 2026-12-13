extends Node2D
class_name MutantRig
## Data-driven rigid-part skeleton. AnimationPlayer is advanced manually so the
## combat adapter, hit stop, preview scrubber and impact signals share one clock.

signal impact_reached
signal motion_finished(state_name: String)

const DEFAULT_RIG: String = "res://Assets/Mutants/Cheester/Cheester_Rig.json"
const DEFAULT_MOTION: String = "res://Assets/Mutants/Cheester/Cheester_Motion.json"
const MASTER: String = "res://Assets/Mutants/Cheester/Cheester_Keyed.png"
const SHARED_ASH_DEFEAT: JSON = preload("res://Assets/Mutants/Shared/AshDefeat.json")
# Explicit preloads ensure split JSON clips are included in exported games.
# Future converted mutants can add their clip resources here, or use inline clips.
const SPLIT_CLIPS: Dictionary = {
	"res://Assets/Mutants/TideglassRanger/Animations/idle.json": preload("res://Assets/Mutants/TideglassRanger/Animations/idle.json"),
	"res://Assets/Mutants/TideglassRanger/Animations/flex.json": preload("res://Assets/Mutants/TideglassRanger/Animations/flex.json"),
	"res://Assets/Mutants/TideglassRanger/Animations/hurt.json": preload("res://Assets/Mutants/TideglassRanger/Animations/hurt.json"),
	"res://Assets/Mutants/TideglassRanger/Animations/attack_aqua.json": preload("res://Assets/Mutants/TideglassRanger/Animations/attack_aqua.json"),
	"res://Assets/Mutants/RiftBellower/Animations/idle.json": preload("res://Assets/Mutants/RiftBellower/Animations/idle.json"),
	"res://Assets/Mutants/RiftBellower/Animations/flex.json": preload("res://Assets/Mutants/RiftBellower/Animations/flex.json"),
	"res://Assets/Mutants/RiftBellower/Animations/hurt.json": preload("res://Assets/Mutants/RiftBellower/Animations/hurt.json"),
	"res://Assets/Mutants/RiftBellower/Animations/attack_terra.json": preload("res://Assets/Mutants/RiftBellower/Animations/attack_terra.json"),
	"res://Assets/Mutants/RiftBellower/Animations/attack_aether.json": preload("res://Assets/Mutants/RiftBellower/Animations/attack_aether.json"),
	"res://Assets/Mutants/Pyro/Animations/idle.json": preload("res://Assets/Mutants/Pyro/Animations/idle.json"),
	"res://Assets/Mutants/Pyro/Animations/flex.json": preload("res://Assets/Mutants/Pyro/Animations/flex.json"),
	"res://Assets/Mutants/Pyro/Animations/attack_pyro.json": preload("res://Assets/Mutants/Pyro/Animations/attack_pyro.json"),
	"res://Assets/Mutants/Pyro/Animations/hurt.json": preload("res://Assets/Mutants/Pyro/Animations/hurt.json"),
	"res://Assets/Mutants/Umbra/Animations/idle.json": preload("res://Assets/Mutants/Umbra/Animations/idle.json"),
	"res://Assets/Mutants/Umbra/Animations/flex.json": preload("res://Assets/Mutants/Umbra/Animations/flex.json"),
	"res://Assets/Mutants/Umbra/Animations/attack_umbra.json": preload("res://Assets/Mutants/Umbra/Animations/attack_umbra.json"),
	"res://Assets/Mutants/Umbra/Animations/hurt.json": preload("res://Assets/Mutants/Umbra/Animations/hurt.json"),
	"res://Assets/Mutants/Aether/Animations/idle.json": preload("res://Assets/Mutants/Aether/Animations/idle.json"),
	"res://Assets/Mutants/Aether/Animations/flex.json": preload("res://Assets/Mutants/Aether/Animations/flex.json"),
	"res://Assets/Mutants/Aether/Animations/attack_aether.json": preload("res://Assets/Mutants/Aether/Animations/attack_aether.json"),
	"res://Assets/Mutants/Aether/Animations/hurt.json": preload("res://Assets/Mutants/Aether/Animations/hurt.json"),
	"res://Assets/Mutants/Mecha/Animations/idle.json": preload("res://Assets/Mutants/Mecha/Animations/idle.json"),
	"res://Assets/Mutants/Mecha/Animations/flex.json": preload("res://Assets/Mutants/Mecha/Animations/flex.json"),
	"res://Assets/Mutants/Mecha/Animations/attack_mecha.json": preload("res://Assets/Mutants/Mecha/Animations/attack_mecha.json"),
	"res://Assets/Mutants/Mecha/Animations/hurt.json": preload("res://Assets/Mutants/Mecha/Animations/hurt.json"),
	"res://Assets/Mutants/Terra/Animations/idle.json": preload("res://Assets/Mutants/Terra/Animations/idle.json"),
	"res://Assets/Mutants/Terra/Animations/flex.json": preload("res://Assets/Mutants/Terra/Animations/flex.json"),
	"res://Assets/Mutants/Terra/Animations/attack_terra.json": preload("res://Assets/Mutants/Terra/Animations/attack_terra.json"),
	"res://Assets/Mutants/Terra/Animations/hurt.json": preload("res://Assets/Mutants/Terra/Animations/hurt.json"),
	"res://Assets/Mutants/Aqua/Animations/idle.json": preload("res://Assets/Mutants/Aqua/Animations/idle.json"),
	"res://Assets/Mutants/Aqua/Animations/flex.json": preload("res://Assets/Mutants/Aqua/Animations/flex.json"),
	"res://Assets/Mutants/Aqua/Animations/attack_aqua.json": preload("res://Assets/Mutants/Aqua/Animations/attack_aqua.json"),
	"res://Assets/Mutants/Aqua/Animations/hurt.json": preload("res://Assets/Mutants/Aqua/Animations/hurt.json"),
	"res://Assets/Mutants/Prism/Animations/idle.json": preload("res://Assets/Mutants/Prism/Animations/idle.json"),
	"res://Assets/Mutants/Prism/Animations/flex.json": preload("res://Assets/Mutants/Prism/Animations/flex.json"),
	"res://Assets/Mutants/Prism/Animations/attack_prism.json": preload("res://Assets/Mutants/Prism/Animations/attack_prism.json"),
	"res://Assets/Mutants/Prism/Animations/hurt.json": preload("res://Assets/Mutants/Prism/Animations/hurt.json"),
	"res://Assets/Mutants/Gravebound/Animations/idle.json": preload("res://Assets/Mutants/Gravebound/Animations/idle.json"),
	"res://Assets/Mutants/Gravebound/Animations/flex.json": preload("res://Assets/Mutants/Gravebound/Animations/flex.json"),
	"res://Assets/Mutants/Gravebound/Animations/attack_umbra.json": preload("res://Assets/Mutants/Gravebound/Animations/attack_umbra.json"),
	"res://Assets/Mutants/Gravebound/Animations/attack_terra.json": preload("res://Assets/Mutants/Gravebound/Animations/attack_terra.json"),
	"res://Assets/Mutants/Gravebound/Animations/hurt.json": preload("res://Assets/Mutants/Gravebound/Animations/hurt.json"),
	"res://Assets/Mutants/AbyssalDiver/Animations/idle.json": preload("res://Assets/Mutants/AbyssalDiver/Animations/idle.json"),
	"res://Assets/Mutants/AbyssalDiver/Animations/flex.json": preload("res://Assets/Mutants/AbyssalDiver/Animations/flex.json"),
	"res://Assets/Mutants/AbyssalDiver/Animations/attack_aqua.json": preload("res://Assets/Mutants/AbyssalDiver/Animations/attack_aqua.json"),
	"res://Assets/Mutants/AbyssalDiver/Animations/attack_mecha.json": preload("res://Assets/Mutants/AbyssalDiver/Animations/attack_mecha.json"),
	"res://Assets/Mutants/AbyssalDiver/Animations/attack_umbra.json": preload("res://Assets/Mutants/AbyssalDiver/Animations/attack_umbra.json"),
	"res://Assets/Mutants/AbyssalDiver/Animations/hurt.json": preload("res://Assets/Mutants/AbyssalDiver/Animations/hurt.json"),
	"res://Assets/Mutants/SkeletonKing/Animations/idle.json": preload("res://Assets/Mutants/SkeletonKing/Animations/idle.json"),
	"res://Assets/Mutants/SkeletonKing/Animations/flex.json": preload("res://Assets/Mutants/SkeletonKing/Animations/flex.json"),
	"res://Assets/Mutants/SkeletonKing/Animations/attack_umbra.json": preload("res://Assets/Mutants/SkeletonKing/Animations/attack_umbra.json"),
	"res://Assets/Mutants/SkeletonKing/Animations/attack_terra.json": preload("res://Assets/Mutants/SkeletonKing/Animations/attack_terra.json"),
	"res://Assets/Mutants/SkeletonKing/Animations/attack_mecha.json": preload("res://Assets/Mutants/SkeletonKing/Animations/attack_mecha.json"),
	"res://Assets/Mutants/SkeletonKing/Animations/hurt.json": preload("res://Assets/Mutants/SkeletonKing/Animations/hurt.json"),
	"res://Assets/Mutants/DreadCavalier/Animations/idle.json": preload("res://Assets/Mutants/DreadCavalier/Animations/idle.json"),
	"res://Assets/Mutants/DreadCavalier/Animations/flex.json": preload("res://Assets/Mutants/DreadCavalier/Animations/flex.json"),
	"res://Assets/Mutants/DreadCavalier/Animations/attack_umbra.json": preload("res://Assets/Mutants/DreadCavalier/Animations/attack_umbra.json"),
	"res://Assets/Mutants/DreadCavalier/Animations/attack_terra.json": preload("res://Assets/Mutants/DreadCavalier/Animations/attack_terra.json"),
	"res://Assets/Mutants/DreadCavalier/Animations/attack_aether.json": preload("res://Assets/Mutants/DreadCavalier/Animations/attack_aether.json"),
	"res://Assets/Mutants/DreadCavalier/Animations/attack_pyro.json": preload("res://Assets/Mutants/DreadCavalier/Animations/attack_pyro.json"),
	"res://Assets/Mutants/DreadCavalier/Animations/hurt.json": preload("res://Assets/Mutants/DreadCavalier/Animations/hurt.json"),
	"res://Assets/Mutants/EmberSerpent/Animations/idle.json": preload("res://Assets/Mutants/EmberSerpent/Animations/idle.json"),
	"res://Assets/Mutants/EmberSerpent/Animations/flex.json": preload("res://Assets/Mutants/EmberSerpent/Animations/flex.json"),
	"res://Assets/Mutants/EmberSerpent/Animations/attack_pyro.json": preload("res://Assets/Mutants/EmberSerpent/Animations/attack_pyro.json"),
	"res://Assets/Mutants/EmberSerpent/Animations/attack_umbra.json": preload("res://Assets/Mutants/EmberSerpent/Animations/attack_umbra.json"),
	"res://Assets/Mutants/EmberSerpent/Animations/attack_aether.json": preload("res://Assets/Mutants/EmberSerpent/Animations/attack_aether.json"),
	"res://Assets/Mutants/EmberSerpent/Animations/attack_terra.json": preload("res://Assets/Mutants/EmberSerpent/Animations/attack_terra.json"),
	"res://Assets/Mutants/EmberSerpent/Animations/hurt.json": preload("res://Assets/Mutants/EmberSerpent/Animations/hurt.json"),
	"res://Assets/Mutants/CrowReactor/Animations/idle.json": preload("res://Assets/Mutants/CrowReactor/Animations/idle.json"),
	"res://Assets/Mutants/CrowReactor/Animations/flex.json": preload("res://Assets/Mutants/CrowReactor/Animations/flex.json"),
	"res://Assets/Mutants/CrowReactor/Animations/flex_spark.json": preload("res://Assets/Mutants/CrowReactor/Animations/flex_spark.json"),
	"res://Assets/Mutants/CrowReactor/Animations/attack_mecha.json": preload("res://Assets/Mutants/CrowReactor/Animations/attack_mecha.json"),
	"res://Assets/Mutants/CrowReactor/Animations/attack_umbra.json": preload("res://Assets/Mutants/CrowReactor/Animations/attack_umbra.json"),
	"res://Assets/Mutants/CrowReactor/Animations/attack_pyro.json": preload("res://Assets/Mutants/CrowReactor/Animations/attack_pyro.json"),
	"res://Assets/Mutants/CrowReactor/Animations/hurt.json": preload("res://Assets/Mutants/CrowReactor/Animations/hurt.json"),
	"res://Assets/Mutants/WolfskinWarden/Animations/idle.json": preload("res://Assets/Mutants/WolfskinWarden/Animations/idle.json"),
	"res://Assets/Mutants/WolfskinWarden/Animations/flex.json": preload("res://Assets/Mutants/WolfskinWarden/Animations/flex.json"),
	"res://Assets/Mutants/WolfskinWarden/Animations/attack_terra.json": preload("res://Assets/Mutants/WolfskinWarden/Animations/attack_terra.json"),
	"res://Assets/Mutants/WolfskinWarden/Animations/attack_umbra.json": preload("res://Assets/Mutants/WolfskinWarden/Animations/attack_umbra.json"),
	"res://Assets/Mutants/WolfskinWarden/Animations/attack_aether.json": preload("res://Assets/Mutants/WolfskinWarden/Animations/attack_aether.json"),
	"res://Assets/Mutants/WolfskinWarden/Animations/hurt.json": preload("res://Assets/Mutants/WolfskinWarden/Animations/hurt.json"),
	"res://Assets/Mutants/CrystallineSovereign/Animations/idle.json": preload("res://Assets/Mutants/CrystallineSovereign/Animations/idle.json"),
	"res://Assets/Mutants/CrystallineSovereign/Animations/flex.json": preload("res://Assets/Mutants/CrystallineSovereign/Animations/flex.json"),
	"res://Assets/Mutants/CrystallineSovereign/Animations/attack_prism.json": preload("res://Assets/Mutants/CrystallineSovereign/Animations/attack_prism.json"),
	"res://Assets/Mutants/CrystallineSovereign/Animations/attack_umbra.json": preload("res://Assets/Mutants/CrystallineSovereign/Animations/attack_umbra.json"),
	"res://Assets/Mutants/CrystallineSovereign/Animations/attack_aether.json": preload("res://Assets/Mutants/CrystallineSovereign/Animations/attack_aether.json"),
	"res://Assets/Mutants/CrystallineSovereign/Animations/attack_terra.json": preload("res://Assets/Mutants/CrystallineSovereign/Animations/attack_terra.json"),
	"res://Assets/Mutants/CrystallineSovereign/Animations/hurt.json": preload("res://Assets/Mutants/CrystallineSovereign/Animations/hurt.json"),
	"res://Assets/Mutants/Cheester/Animations/idle.json": preload("res://Assets/Mutants/Cheester/Animations/idle.json"),
	"res://Assets/Mutants/Cheester/Animations/flex.json": preload("res://Assets/Mutants/Cheester/Animations/flex.json"),
	"res://Assets/Mutants/Cheester/Animations/hurt.json": preload("res://Assets/Mutants/Cheester/Animations/hurt.json"),
	"res://Assets/Mutants/Cheester/Animations/attack_mecha.json": preload("res://Assets/Mutants/Cheester/Animations/attack_mecha.json"),
	"res://Assets/Mutants/Cheester/Animations/attack_terra.json": preload("res://Assets/Mutants/Cheester/Animations/attack_terra.json"),
}
const PYRO_FLAME_SHADER: Shader = preload("res://Scripts/Shaders/PyroFlame.gdshader")
const AQUA_WATER_SHADER: Shader = preload("res://Scripts/Shaders/AquaWater.gdshader")
const AETHER_GLOW_SHADER: Shader = preload("res://Scripts/Shaders/AetherGlow.gdshader")
const UMBRA_SHADOW_SHADER: Shader = preload("res://Scripts/Shaders/UmbraShadow.gdshader")
const MECHA_POWER_SHADER: Shader = preload("res://Scripts/Shaders/MechaPower.gdshader")
const PRISM_REFRACTION_SHADER: Shader = preload("res://Scripts/Shaders/PrismRefraction.gdshader")
const CROW_SURFACE_MAPPER = preload("res://Scripts/Mutants/CrowReactorSurfaceMapper.gd")
const CROW_SURFACE_SHADER: Shader = preload("res://Scripts/Shaders/CrowReactorSurface.gdshader")
const CROW_REACTOR_SHADER: Shader = preload("res://Scripts/Shaders/CrowReactorGlow.gdshader")
const EMBER_SERPENT_SHADER: Shader = preload("res://Scripts/Shaders/EmberSerpentGlow.gdshader")
const SERPENT_IDLE_SURFACE_SHADER: Shader = preload("res://Scripts/Shaders/EmberSerpentIdleSurface.gdshader")
const GRAVEBOUND_GLOW_SHADER: Shader = preload("res://Scripts/Shaders/GraveboundGlow.gdshader")

var native_faces_left: bool = false
var skeleton: Skeleton2D
var player: AnimationPlayer
var bones: Dictionary = {}
var art: Dictionary = {}
var motions: Dictionary = {}
var master_size := Vector2(2624, 1536)
var state: String = "idle"
var elapsed: float = 0.0
var finished: bool = false
var auto_flex: bool = true
var debug_bones: bool = false
var personality_motion: String = "flex"
var _impact_sent: bool = false
var _idle_remaining: float = 6.0
var _rng := RandomNumberGenerator.new()
var _art_layer: Node2D
var _glow: Node2D
var _cheester_idle_aura: Node2D
var _warden_idle_mist: Node2D
var _warden_flex_spirit: Node2D
var _warden_hurt_flecks: Node2D
var _sovereign_idle_aura: Node2D
var _sovereign_flex_aura: Node2D
var _sovereign_hurt_crystals: Node2D
var _cheester_hurt_reactor: Node2D
var _cheester_flex_effects: Array[Node2D] = []
var _blink: Node2D
var defeat_debris: RigDefeatDebris # Legacy API: shared ash does not use fragments.
var _ash_defeat: RigAshDefeat
var _defeat_canvas_modulates: Dictionary = {}
var _socket_tracks: Dictionary = {}
var _joint_support: Dictionary = {}
var _flame_materials: Array[ShaderMaterial] = []
var _flame_clock: float = 0.0
var _ember_nodes: Array[Node2D] = []
var _pyro_idle_field: Node2D
var _pyro_flex_field: Node2D
var _pyro_hurt_field: Node2D
var _mouth: Node2D
var _flex_fire_nodes: Array[Node2D] = []
var _water_materials: Array[ShaderMaterial] = []
var _water_ambient: Node2D
var _aqua_idle_field: Node2D
var _aqua_flex_field: Node2D
var _aqua_hurt_field: Node2D
var _terra_ambient: Node2D
var _terra_idle_field: Node2D
var _terra_flex_field: Node2D
var _terra_hurt_field: Node2D
var _terra_pebble: Node2D
var _aether_materials: Array[ShaderMaterial] = []
var _aether_wisps: Array[Node2D] = []
var _aether_idle_field: Node2D
var _aether_flex_field: Node2D
var _aether_hurt_field: Node2D
var _umbra_materials: Array[ShaderMaterial] = []
var _umbra_wisps: Array[Node2D] = []
var _umbra_idle_field: Node2D
var _umbra_flex_field: Node2D
var _umbra_hurt_field: Node2D
var _mecha_materials: Array[ShaderMaterial] = []
var _mecha_systems: Array[Node2D] = []
var _mecha_idle_field: Node2D
var _mecha_flex_field: Node2D
var _mecha_hurt_field: Node2D
var _prism_materials: Array[ShaderMaterial] = []
var _prism_systems: Array[Node2D] = []
var _prism_idle_field: Node2D
var _prism_flex_field: Node2D
var _prism_hurt_field: Node2D
var _grave_materials: Array[ShaderMaterial] = []
var _grave_ambient: Array[Node2D] = []
var _grave_idle_field: Node2D
var _grave_flex_field: Node2D
var _grave_hurt_field: Node2D
var _diver_ambient: Node2D
var _diver_idle_field: Node2D
var _diver_flex_field: Node2D
var _diver_hurt_field: Node2D
var _king_ambient: Array[Node2D] = []
var _king_idle_field: Node2D
var _king_flex_field: Node2D
var _king_hurt_field: Node2D
var _cavalier_ambient: Array[Node2D] = []
var _cavalier_idle_field: Node2D
var _cavalier_flex_field: Node2D
var _cavalier_hurt_field: Node2D
var _serpent_materials: Array[ShaderMaterial] = []
var _serpent_ambient: Array[Node2D] = []
var _crow_materials: Array[ShaderMaterial] = []
var _crow_ambient: Array[Node2D] = []
var _crow_idle_field: Node2D
var _crow_flex: Node2D
var _crow_defeat: Node2D
var _serpent_idle_surface: Sprite2D
var _serpent_idle_material: ShaderMaterial
var _serpent_idle_field: Node2D
var _serpent_flex_cinder: Node2D
var _serpent_hurt_sparks: Node2D
var _crow_surface: Sprite2D
var _crow_surface_material: ShaderMaterial
var _crow_master_joints: Dictionary = {}

func build(rig_path: String = DEFAULT_RIG, motion_path: String = DEFAULT_MOTION) -> bool:
	if skeleton != null:
		return true
	var rig_data: Variant = JSON.parse_string(FileAccess.get_file_as_string(rig_path))
	var motion_data: Variant = JSON.parse_string(FileAccess.get_file_as_string(motion_path))
	if rig_data is not Dictionary or motion_data is not Dictionary:
		push_error("MutantRig: invalid rig or motion JSON")
		return false
	var parts: Dictionary = rig_data.get("parts", {})
	var settings: Dictionary = motion_data
	native_faces_left = bool(settings.get("native_faces_left", false))
	_joint_support = settings.get("joint_support", {})
	master_size = _vec(rig_data.get("master_size", [2624, 1536]))
	motions = (settings.get("animations", {}) as Dictionary).duplicate(true)
	var separate: Variant = settings.get("animation_files", {})
	if not separate is Dictionary:
		push_error("MutantRig: animation_files must be a dictionary")
		return false
	for key in separate:
		var path: String = str(separate[key])
		if motions.has(key) or not SPLIT_CLIPS.has(path):
			push_error("MutantRig: duplicate or unregistered animation file: " + path)
			return false
		var resource: JSON = SPLIT_CLIPS[path] as JSON
		if not resource or not resource.data is Dictionary or not resource.data.has("poses"):
			push_error("MutantRig: invalid animation file: " + path)
			return false
		motions[str(key)] = (resource.data as Dictionary).duplicate(true)
	# All combatants inherit the same original defeat timeline; legacy JSON clips
	# remain on disk for history but are not selected by the live rig.
	motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)
	if parts.is_empty() or motions.is_empty():
		return false
	_rng.randomize()
	_reset_idle_delay()
	skeleton = Skeleton2D.new()
	skeleton.name = "Skeleton2D"
	add_child(skeleton)
	var root := Bone2D.new()
	root.name = "root"
	root.set_autocalculate_length_and_angle(false)
	root.length = 90.0
	skeleton.add_child(root)
	bones["root"] = root
	var joints: Dictionary = {"root": Vector2(master_size.x * 0.5, master_size.y)}
	var overrides: Dictionary = settings.get("joint_overrides", {})
	for part_name in parts:
		joints[part_name] = _vec(overrides.get(part_name, parts[part_name]["joint_in_master"]))
	if bool(settings.get("crow_single_surface", false)):
		_crow_master_joints = joints.duplicate(true)
	# The cutter's manifest is not parent-first (head precedes torso).
	var pending: Array = parts.keys()
	while not pending.is_empty():
		var progress: bool = false
		for part_name in pending.duplicate():
			var parent_name: String = str(parts[part_name]["parent"])
			if not bones.has(parent_name):
				continue
			var bone := Bone2D.new()
			bone.name = str(part_name)
			bone.set_autocalculate_length_and_angle(false)
			bone.length = 90.0
			bone.position = (joints[part_name] as Vector2) - (joints[parent_name] as Vector2)
			(bones[parent_name] as Bone2D).add_child(bone)
			bone.rest = bone.transform
			bones[part_name] = bone
			pending.erase(part_name)
			progress = true
		if not progress:
			push_error("MutantRig: missing parent or cyclic bone hierarchy")
			return false
	root.rest = root.transform
	# Flat paint layer follows bone transforms. Sibling order gives the manifest's
	# ABSOLUTE part ordering without leaking z=70 into arena HUD/other fighters.
	_art_layer = Node2D.new()
	_art_layer.name = "Art"
	add_child(_art_layer)
	var runtime_parts: Dictionary = settings.get("runtime_parts", {})
	var paint_order: Array = parts.keys()
	paint_order.sort_custom(func(a: String, b: String) -> bool: return int(runtime_parts.get(a, parts[a])["z"]) < int(runtime_parts.get(b, parts[b])["z"]))
	for part_name in paint_order:
		var part: Dictionary = parts[part_name]
		var runtime: Dictionary = runtime_parts.get(part_name, {})
		var sprite := Sprite2D.new()
		sprite.name = str(part_name)
		var image_path: String = rig_path.get_base_dir().path_join(str(runtime.get("image", part["image"])))
		sprite.texture = load(image_path) as Texture2D
		sprite.centered = false
		var source_origin: Vector2 = _vec(part["joint_in_master"]) - _vec(part["pivot"])
		var runtime_origin: Vector2 = _vec(runtime["origin"]) if runtime.has("origin") else source_origin
		sprite.offset = runtime_origin - (joints[part_name] as Vector2)
		sprite.set_meta("runtime_offset", sprite.offset)
		sprite.set_meta("source_offset", source_origin - (joints[part_name] as Vector2))
		sprite.set_meta("runtime_path", image_path)
		sprite.set_meta("source_path", rig_path.get_base_dir().path_join(str(part["image"])))
		if part_name in settings.get("flame_parts", []):
			var fire := ShaderMaterial.new()
			fire.shader = PYRO_FLAME_SHADER
			sprite.material = fire
			_flame_materials.append(fire)
		if part_name in settings.get("water_parts", []):
			var water := ShaderMaterial.new()
			water.shader = AQUA_WATER_SHADER
			sprite.material = water
			_water_materials.append(water)
		if part_name in settings.get("aether_parts", []):
			var light := ShaderMaterial.new()
			light.shader = AETHER_GLOW_SHADER
			sprite.material = light
			_aether_materials.append(light)
		if part_name in settings.get("umbra_parts", []):
			var shadow := ShaderMaterial.new()
			shadow.shader = UMBRA_SHADOW_SHADER
			sprite.material = shadow
			_umbra_materials.append(shadow)
		if part_name in settings.get("mecha_parts", []) or part_name in settings.get("diver_parts", []):
			var power := ShaderMaterial.new()
			power.shader = MECHA_POWER_SHADER
			sprite.material = power
			_mecha_materials.append(power)
		if part_name in settings.get("prism_parts", []):
			var prism := ShaderMaterial.new()
			prism.shader = PRISM_REFRACTION_SHADER
			sprite.material = prism
			_prism_materials.append(prism)
		if part_name in settings.get("grave_parts", []) or part_name in settings.get("king_parts", []) or part_name in settings.get("cavalier_parts", []):
			var grave := ShaderMaterial.new()
			grave.shader = GRAVEBOUND_GLOW_SHADER
			sprite.material = grave
			_grave_materials.append(grave)
		if part_name in settings.get("serpent_parts", []):
			var ember := ShaderMaterial.new()
			ember.shader = EMBER_SERPENT_SHADER
			sprite.material = ember
			_serpent_materials.append(ember)
		if part_name in settings.get("crow_parts", []):
			var reactor := ShaderMaterial.new()
			reactor.shader = CROW_REACTOR_SHADER
			sprite.material = reactor
			_crow_materials.append(reactor)
		_art_layer.add_child(sprite)
		art[part_name] = sprite
	if bool(settings.get("serpent_idle_surface", false)):
		_serpent_idle_surface = Sprite2D.new()
		_serpent_idle_surface.name = "ContinuousSerpentIdle"
		_serpent_idle_surface.centered = false
		_serpent_idle_surface.texture = load(rig_path.get_base_dir().path_join(str(rig_data.get("master", "")))) as Texture2D
		_serpent_idle_material = ShaderMaterial.new()
		_serpent_idle_material.shader = SERPENT_IDLE_SURFACE_SHADER
		_serpent_idle_surface.material = _serpent_idle_material
		add_child(_serpent_idle_surface)
		_serpent_idle_field = preload("res://Scripts/Mutants/EmberSerpentIdleField.gd").new()
		_serpent_idle_field.name = "EmberCoilField"
		add_child(_serpent_idle_field)
		move_child(_serpent_idle_field, _art_layer.get_index())
		_serpent_idle_field.call("setup", master_size)
		_serpent_flex_cinder = preload("res://Scripts/Mutants/EmberSerpentCinder.gd").new()
		_serpent_flex_cinder.name = "CinderCuriosity"
		add_child(_serpent_flex_cinder)
		_serpent_hurt_sparks = preload("res://Scripts/Mutants/EmberSerpentHurtSparks.gd").new()
		_serpent_hurt_sparks.name = "EmberRecoilSparks"
		add_child(_serpent_hurt_sparks)
	if bool(settings.get("crow_single_surface", false)):
		# The skeleton remains the control rig, but no cutout pieces are drawn.
		# This character renders as one flexible image so joints cannot separate.
		for part_name in art:
			(art[part_name] as Sprite2D).hide()
		_crow_surface = Sprite2D.new()
		_crow_surface.name = "ContinuousCrowSurface"
		_crow_surface.centered = false
		_crow_surface.position = Vector2(-master_size.x * 0.5, -master_size.y)
		_crow_surface.texture = load(rig_path.get_base_dir().path_join(str(rig_data.get("master", "")))) as Texture2D
		_crow_surface_material = ShaderMaterial.new()
		_crow_surface_material.shader = CROW_SURFACE_SHADER
		_crow_surface.material = _crow_surface_material
		add_child(_crow_surface)
		_crow_defeat = preload("res://Scripts/Mutants/CrowReactorDefeat.gd").new()
		_crow_defeat.name = "ReactorMeltdown"
		add_child(_crow_defeat)
	if bool(settings.get("crow_ambient", false)) and is_instance_valid(_crow_surface):
		_crow_idle_field = preload("res://Scripts/Mutants/CrowIdleField.gd").new()
		_crow_idle_field.name = "CrowIdleField"
		add_child(_crow_idle_field)
		move_child(_crow_idle_field, _crow_surface.get_index())
		_crow_idle_field.call("setup", master_size)
	if bool(settings.get("crow_ambient", false)):
		for item in [["pack", "core", Vector2(-145, -70)], ["pack", "vent", Vector2(-190, -225)], ["head", "eye", Vector2(75, -120)]]:
			var part_name: String = item[0]
			if not art.has(part_name):
				continue
			var effect: Node2D = preload("res://Scripts/Mutants/CrowReactorIdle.gd").new()
			effect.name = "Reactor_" + str(item[1])
			effect.set("mode", item[1])
			effect.position = item[2]
			if is_instance_valid(_crow_surface):
				effect.set_meta("crow_parent", part_name)
				effect.set_meta("crow_offset", item[2])
				effect.set_meta("crow_joint", joints[part_name])
				add_child(effect)
			else:
				(art[part_name] as Sprite2D).add_child(effect)
			_crow_ambient.append(effect)
	if bool(settings.get("crow_flex", false)):
		_crow_flex = preload("res://Scripts/Mutants/CrowReactorFlex.gd").new()
		_crow_flex.name = "CatchTheCore"
		add_child(_crow_flex)
	if bool(settings.get("serpent_ambient", false)):
		for item in [["head", "head", Vector2(90, 40)], ["tail_flame", "tail", Vector2(-30, -30)], ["body_3", "spine", Vector2(0, -55)], ["body_6", "spine", Vector2(0, -45)]]:
			var part_name: String = item[0]
			if not art.has(part_name):
				continue
			var ember: Node2D = preload("res://Scripts/Mutants/EmberSerpentAmbient.gd").new()
			ember.name = "Embers_" + part_name
			ember.set("mode", item[1])
			ember.position = item[2]
			(art[part_name] as Sprite2D).add_child(ember)
			_serpent_ambient.append(ember)
	if bool(settings.get("cavalier_idle_field", false)):
		_cavalier_idle_field = preload("res://Scripts/Mutants/DreadCavalierIdleField.gd").new()
		_cavalier_idle_field.name = "SpectralVigilField"
		add_child(_cavalier_idle_field)
		move_child(_cavalier_idle_field, _art_layer.get_index())
		_cavalier_idle_field.call("setup", master_size)
		_cavalier_flex_field = preload("res://Scripts/Mutants/DreadCavalierFlexField.gd").new()
		_cavalier_flex_field.name = "SpectralSaluteField"
		add_child(_cavalier_flex_field)
		move_child(_cavalier_flex_field, _art_layer.get_index())
		_cavalier_flex_field.call("setup", master_size)
		_cavalier_hurt_field = preload("res://Scripts/Mutants/DreadCavalierHurtField.gd").new()
		_cavalier_hurt_field.name = "SpectralRecoilField"
		add_child(_cavalier_hurt_field)
		move_child(_cavalier_hurt_field, _art_layer.get_index())
		_cavalier_hurt_field.call("setup", master_size)
	if bool(settings.get("cavalier_ambient", false)):
		for item in [["horse_head", "horse", Vector2(25, -5)], ["rider_head", "rider", Vector2(0, -28)], ["mane", "mane", Vector2(20, -75)], ["scythe", "scythe", Vector2(-210, -155)]]:
			var part_name: String = item[0]
			if not art.has(part_name):
				continue
			var aura: Node2D = preload("res://Scripts/Mutants/DreadCavalierAmbient.gd").new()
			aura.name = "Spectral_" + str(item[1])
			aura.set("mode", item[1])
			aura.position = item[2]
			(art[part_name] as Sprite2D).add_child(aura)
			_cavalier_ambient.append(aura)
	if bool(settings.get("king_idle_field", false)):
		_king_idle_field = preload("res://Scripts/Mutants/SkeletonKingIdleField.gd").new()
		_king_idle_field.name = "ThroneVigilField"
		add_child(_king_idle_field)
		move_child(_king_idle_field, _art_layer.get_index())
		_king_idle_field.call("setup", master_size)
		_king_flex_field = preload("res://Scripts/Mutants/SkeletonKingFlexField.gd").new()
		_king_flex_field.name = "RoyalDecreeField"
		add_child(_king_flex_field)
		move_child(_king_flex_field, _art_layer.get_index())
		_king_flex_field.call("setup", master_size)
		_king_hurt_field = preload("res://Scripts/Mutants/SkeletonKingHurtField.gd").new()
		_king_hurt_field.name = "CrownedRecoilField"
		add_child(_king_hurt_field)
		move_child(_king_hurt_field, _art_layer.get_index())
		_king_hurt_field.call("setup", master_size)
	if bool(settings.get("king_ambient", false)):
		for part_name in ["head", "staff"]:
			if not art.has(part_name):
				continue
			var aura: Node2D = preload("res://Scripts/Mutants/SkeletonKingAmbient.gd").new()
			aura.name = "RoyalStaffAura" if part_name == "staff" else "RoyalEyesAndWisp"
			aura.set("staff_mode", part_name == "staff")
			aura.position = Vector2(-60, -245) if part_name == "staff" else Vector2(0, -60)
			(art[part_name] as Sprite2D).add_child(aura)
			_king_ambient.append(aura)
	if bool(settings.get("diver_idle_field", false)):
		_diver_idle_field = preload("res://Scripts/Mutants/AbyssalDiverIdleField.gd").new()
		_diver_idle_field.name = "PressureWatchField"
		add_child(_diver_idle_field)
		move_child(_diver_idle_field, _art_layer.get_index())
		_diver_idle_field.call("setup", master_size)
		_diver_flex_field = preload("res://Scripts/Mutants/AbyssalDiverFlexField.gd").new()
		_diver_flex_field.name = "BubbleInspectionField"
		add_child(_diver_flex_field)
		move_child(_diver_flex_field, _art_layer.get_index())
		_diver_flex_field.call("setup", master_size)
		_diver_hurt_field = preload("res://Scripts/Mutants/AbyssalDiverHurtField.gd").new()
		_diver_hurt_field.name = "PressureShockField"
		add_child(_diver_hurt_field)
		move_child(_diver_hurt_field, _art_layer.get_index())
		_diver_hurt_field.call("setup", master_size)
	if bool(settings.get("diver_ambient", false)):
		_diver_ambient = preload("res://Scripts/Mutants/AbyssalDiverAmbient.gd").new()
		_diver_ambient.name = "AbyssalBubbles"
		_diver_ambient.position = Vector2(-master_size.x * 0.5, -master_size.y)
		add_child(_diver_ambient)
	if bool(settings.get("aqua_idle_field", false)):
		_aqua_idle_field = preload("res://Scripts/Mutants/AquaIdleField.gd").new()
		_aqua_idle_field.name = "TidekeeperField"
		add_child(_aqua_idle_field)
		move_child(_aqua_idle_field, _art_layer.get_index())
		_aqua_idle_field.call("setup", master_size)
		_aqua_hurt_field = preload("res://Scripts/Mutants/AquaHurtField.gd").new()
		_aqua_hurt_field.name = "RippleRecoilField"
		add_child(_aqua_hurt_field)
		move_child(_aqua_hurt_field, _art_layer.get_index())
		_aqua_hurt_field.call("setup", master_size)
		if art.has("orb"):
			_aqua_flex_field = preload("res://Scripts/Mutants/AquaFlexField.gd").new()
			_aqua_flex_field.name = "OrbTossDroplets"
			(art["orb"] as Sprite2D).add_child(_aqua_flex_field)
	if bool(settings.get("aqua_ambient", false)):
		_water_ambient = preload("res://Scripts/Mutants/AquaAmbient.gd").new()
		_water_ambient.name = "WaterAndRipples"
		_water_ambient.position = Vector2(-master_size.x * 0.5, -master_size.y)
		add_child(_water_ambient)
		move_child(_water_ambient, _art_layer.get_index())
	if bool(settings.get("terra_idle_field", false)):
		_terra_idle_field = preload("res://Scripts/Mutants/TerraIdleField.gd").new()
		_terra_idle_field.name = "StoneSentinelField"
		add_child(_terra_idle_field)
		move_child(_terra_idle_field, _art_layer.get_index())
		_terra_idle_field.call("setup", master_size)
		_terra_flex_field = preload("res://Scripts/Mutants/TerraFlexField.gd").new()
		_terra_flex_field.name = "PebbleInspectionField"
		add_child(_terra_flex_field)
		move_child(_terra_flex_field, _art_layer.get_index())
		_terra_flex_field.call("setup", master_size)
		_terra_hurt_field = preload("res://Scripts/Mutants/TerraHurtField.gd").new()
		_terra_hurt_field.name = "StoneRecoilField"
		add_child(_terra_hurt_field)
		move_child(_terra_hurt_field, _art_layer.get_index())
		_terra_hurt_field.call("setup", master_size)
	if bool(settings.get("terra_ambient", false)):
		_terra_ambient = preload("res://Scripts/Mutants/TerraAmbient.gd").new()
		_terra_ambient.name = "SettlingDust"
		_terra_ambient.position = Vector2(-master_size.x * 0.5, -master_size.y)
		add_child(_terra_ambient)
		move_child(_terra_ambient, _art_layer.get_index())
	if bool(settings.get("terra_personality", false)) and art.has("fist_r"):
		_terra_pebble = preload("res://Scripts/Mutants/TerraPebble.gd").new()
		_terra_pebble.name = "PersonalityPebble"
		(art["fist_r"] as Sprite2D).add_child(_terra_pebble)
	if bool(settings.get("aether_idle_field", false)):
		_aether_idle_field = preload("res://Scripts/Mutants/AetherIdleField.gd").new()
		_aether_idle_field.name = "CelestialVigilField"
		add_child(_aether_idle_field)
		move_child(_aether_idle_field, _art_layer.get_index())
		_aether_idle_field.call("setup", master_size)
		_aether_flex_field = preload("res://Scripts/Mutants/AetherFlexField.gd").new()
		_aether_flex_field.name = "WispGreetingField"
		add_child(_aether_flex_field)
		move_child(_aether_flex_field, _art_layer.get_index())
		_aether_flex_field.call("setup", master_size)
		_aether_hurt_field = preload("res://Scripts/Mutants/AetherHurtField.gd").new()
		_aether_hurt_field.name = "StarlightRecoilField"
		add_child(_aether_hurt_field)
		move_child(_aether_hurt_field, _art_layer.get_index())
		_aether_hurt_field.call("setup", master_size)
	if bool(settings.get("aether_ambient", false)):
		for is_foreground in [false, true]:
			var wisps: Node2D = preload("res://Scripts/Mutants/AetherWisps.gd").new()
			wisps.name = "ForeWisps" if is_foreground else "BackWisps"
			wisps.set("foreground", is_foreground)
			wisps.position = Vector2(-master_size.x * 0.5, -master_size.y)
			add_child(wisps)
			if not is_foreground:
				move_child(wisps, _art_layer.get_index())
			_aether_wisps.append(wisps)
	if bool(settings.get("umbra_idle_field", false)):
		_umbra_idle_field = preload("res://Scripts/Mutants/UmbraIdleField.gd").new()
		_umbra_idle_field.name = "ShadowVigilField"
		add_child(_umbra_idle_field)
		move_child(_umbra_idle_field, _art_layer.get_index())
		_umbra_idle_field.call("setup", master_size)
		_umbra_flex_field = preload("res://Scripts/Mutants/UmbraFlexField.gd").new()
		_umbra_flex_field.name = "ShadowCompanionField"
		add_child(_umbra_flex_field)
		move_child(_umbra_flex_field, _art_layer.get_index())
		_umbra_flex_field.call("setup", master_size)
		_umbra_hurt_field = preload("res://Scripts/Mutants/UmbraHurtField.gd").new()
		_umbra_hurt_field.name = "ShadowRecoilField"
		add_child(_umbra_hurt_field)
		move_child(_umbra_hurt_field, _art_layer.get_index())
		_umbra_hurt_field.call("setup", master_size)
	if bool(settings.get("umbra_ambient", false)):
		for is_foreground in [false, true]:
			var wisps: Node2D = preload("res://Scripts/Mutants/UmbraWisps.gd").new()
			wisps.name = "ForeShadows" if is_foreground else "BackShadows"
			wisps.set("foreground", is_foreground)
			wisps.position = Vector2(-master_size.x * 0.5, -master_size.y)
			add_child(wisps)
			if not is_foreground:
				move_child(wisps, _art_layer.get_index())
			_umbra_wisps.append(wisps)
	if bool(settings.get("mecha_idle_field", false)):
		_mecha_idle_field = preload("res://Scripts/Mutants/MechaIdleField.gd").new()
		_mecha_idle_field.name = "ReactorPatrolField"
		add_child(_mecha_idle_field)
		move_child(_mecha_idle_field, _art_layer.get_index())
		_mecha_idle_field.call("setup", master_size)
		_mecha_flex_field = preload("res://Scripts/Mutants/MechaFlexField.gd").new()
		_mecha_flex_field.name = "GearCheckField"
		add_child(_mecha_flex_field)
		move_child(_mecha_flex_field, _art_layer.get_index())
		_mecha_flex_field.call("setup", master_size)
		_mecha_hurt_field = preload("res://Scripts/Mutants/MechaHurtField.gd").new()
		_mecha_hurt_field.name = "CircuitJoltField"
		add_child(_mecha_hurt_field)
		move_child(_mecha_hurt_field, _art_layer.get_index())
		_mecha_hurt_field.call("setup", master_size)
	if bool(settings.get("mecha_ambient", false)) and art.has("torso"):
		var core: Node2D = preload("res://Scripts/Mutants/MechaSystems.gd").new()
		core.name = "ReactorSystems"
		(art["torso"] as Sprite2D).add_child(core)
		_mecha_systems.append(core)
	if bool(settings.get("mecha_personality", false)) and art.has("fist_r"):
		var gear: Node2D = preload("res://Scripts/Mutants/MechaSystems.gd").new()
		gear.name = "MaintenanceGear"
		gear.set("gear_mode", true)
		(art["fist_r"] as Sprite2D).add_child(gear)
		_mecha_systems.append(gear)
	if bool(settings.get("prism_idle_field", false)):
		_prism_idle_field = preload("res://Scripts/Mutants/PrismIdleField.gd").new()
		_prism_idle_field.name = "PrismaticWatchField"
		add_child(_prism_idle_field)
		move_child(_prism_idle_field, _art_layer.get_index())
		_prism_idle_field.call("setup", master_size)
		_prism_flex_field = preload("res://Scripts/Mutants/PrismFlexField.gd").new()
		_prism_flex_field.name = "CrystalCuriosityField"
		add_child(_prism_flex_field)
		move_child(_prism_flex_field, _art_layer.get_index())
		_prism_flex_field.call("setup", master_size)
		_prism_hurt_field = preload("res://Scripts/Mutants/PrismHurtField.gd").new()
		_prism_hurt_field.name = "FacetJoltField"
		add_child(_prism_hurt_field)
		move_child(_prism_hurt_field, _art_layer.get_index())
		_prism_hurt_field.call("setup", master_size)
	if bool(settings.get("prism_ambient", false)) and art.has("torso"):
		var glints: Node2D = preload("res://Scripts/Mutants/PrismSystems.gd").new()
		glints.name = "CrystalGlints"
		(art["torso"] as Sprite2D).add_child(glints)
		_prism_systems.append(glints)
	if bool(settings.get("prism_personality", false)):
		var crystal: Node2D = preload("res://Scripts/Mutants/PrismSystems.gd").new()
		crystal.name = "PersonalityCrystal"
		crystal.set("foreground", true)
		crystal.position = Vector2(-master_size.x * 0.5, -master_size.y)
		add_child(crystal)
		_prism_systems.append(crystal)
	if bool(settings.get("grave_idle_field", false)):
		_grave_idle_field = preload("res://Scripts/Mutants/GraveboundIdleField.gd").new()
		_grave_idle_field.name = "RestlessCairnField"
		add_child(_grave_idle_field)
		move_child(_grave_idle_field, _art_layer.get_index())
		_grave_idle_field.call("setup", master_size)
		_grave_flex_field = preload("res://Scripts/Mutants/GraveboundFlexField.gd").new()
		_grave_flex_field.name = "WaywardWispField"
		add_child(_grave_flex_field)
		move_child(_grave_flex_field, _art_layer.get_index())
		_grave_flex_field.call("setup", master_size)
		_grave_hurt_field = preload("res://Scripts/Mutants/GraveboundHurtField.gd").new()
		_grave_hurt_field.name = "GraveJoltField"
		add_child(_grave_hurt_field)
		move_child(_grave_hurt_field, _art_layer.get_index())
		_grave_hurt_field.call("setup", master_size)
	if bool(settings.get("grave_ambient", false)):
		for is_foreground in [false, true]:
			var ambience: Node2D = preload("res://Scripts/Mutants/GraveboundAmbient.gd").new()
			ambience.name = "ForeGraveWisps" if is_foreground else "BackGraveWisps"
			ambience.set("foreground", is_foreground)
			ambience.position = Vector2(-master_size.x * 0.5, -master_size.y)
			add_child(ambience)
			if not is_foreground:
				move_child(ambience, _art_layer.get_index())
			_grave_ambient.append(ambience)
	if bool(settings.get("pyro_idle_field", false)):
		_pyro_idle_field = preload("res://Scripts/Mutants/PyroIdleField.gd").new()
		_pyro_idle_field.name = "EmberWatchField"
		add_child(_pyro_idle_field)
		move_child(_pyro_idle_field, _art_layer.get_index())
		_pyro_idle_field.call("setup", master_size)
	if bool(settings.get("pyro_flex_field", false)):
		_pyro_flex_field = preload("res://Scripts/Mutants/PyroFlexField.gd").new()
		_pyro_flex_field.name = "FireSnackField"
		add_child(_pyro_flex_field)
		move_child(_pyro_flex_field, _art_layer.get_index())
		_pyro_flex_field.call("setup", master_size)
	if bool(settings.get("pyro_hurt_field", false)):
		_pyro_hurt_field = preload("res://Scripts/Mutants/PyroHurtField.gd").new()
		_pyro_hurt_field.name = "CinderFlinchField"
		add_child(_pyro_hurt_field)
		move_child(_pyro_hurt_field, _art_layer.get_index())
		_pyro_hurt_field.call("setup", master_size)
	if bool(settings.get("pyro_mouth", false)) and art.has("head") and bones.has("jaw"):
		_mouth = preload("res://Scripts/Mutants/PyroMouth.gd").new()
		_mouth.name = "MouthInterior"
		_mouth.set("jaw", bones["jaw"])
		(art["head"] as Sprite2D).add_child(_mouth)
	for part_name in settings.get("embers", {}):
		if not art.has(part_name):
			continue
		var embers: Node2D = preload("res://Scripts/Mutants/PyroEmbers.gd").new()
		embers.name = "Embers"
		embers.set("origins", settings["embers"][part_name])
		embers.position = -(joints[part_name] as Vector2)
		(art[part_name] as Sprite2D).add_child(embers)
		_ember_nodes.append(embers)
	if art.has("head") and settings.has("blink_eyes"):
		_blink = preload("res://Scripts/Mutants/RigBlink.gd").new()
		_blink.set("eyes", settings["blink_eyes"])
		if settings.has("blink_lid_color"):
			_blink.set("lid_color", Color(str(settings["blink_lid_color"])))
		_blink.name = "Eyelids"
		(art["head"] as Sprite2D).add_child(_blink)
		# Eyelid coordinates are local to the original head image, not its pivot.
		_blink.position = (art["head"] as Sprite2D).get_meta("source_offset")
	if bool(settings.get("pyro_flex_fire", false)):
		for part_name in ["torso", "head"]:
			if not art.has(part_name):
				continue
			var flex_fire: Node2D = preload("res://Scripts/Mutants/PyroFlexFire.gd").new()
			flex_fire.name = "PersonalityFire"
			flex_fire.set("eyes_only", part_name == "head")
			flex_fire.position = -(joints[part_name] as Vector2)
			(art[part_name] as Sprite2D).add_child(flex_fire)
			_flex_fire_nodes.append(flex_fire)
	if settings.has("core_glow"):
		var core: Dictionary = settings["core_glow"]
		var core_bone: String = str(core["bone"])
		if art.has(core_bone):
			_glow = preload("res://Scripts/Mutants/RigCoreGlow.gd").new()
			_glow.name = "CorePulse"
			_glow.set("radius", float(core["radius"]))
			_glow.position = _vec(core["point_in_master"]) - (joints[core_bone] as Vector2)
			(art[core_bone] as Sprite2D).add_child(_glow)
			if bool(settings.get("cheester_hurt_reactor", false)):
				_cheester_hurt_reactor = preload("res://Scripts/Mutants/CheesterHurtReactor.gd").new()
				_cheester_hurt_reactor.name = "CheesterHurtReactor"
				_cheester_hurt_reactor.position = _glow.position
				(art[core_bone] as Sprite2D).add_child(_cheester_hurt_reactor)
			if bool(settings.get("cheester_idle_aura", false)):
				_cheester_idle_aura = preload("res://Scripts/Mutants/CheesterIdleAura.gd").new()
				_cheester_idle_aura.name = "CheesterIdleAura"
				_cheester_idle_aura.position = _glow.position
				(art[core_bone] as Sprite2D).add_child(_cheester_idle_aura)
	if bool(settings.get("cheester_flex_reactor", false)):
		for item in [["torso", Vector2(1340, 650), false], ["fist_r", Vector2(2300, 1070), true]]:
			var effect_bone: String = str(item[0])
			if not art.has(effect_bone):
				continue
			var flex_effect: Node2D = preload("res://Scripts/Mutants/CheesterFlexReactor.gd").new()
			flex_effect.name = "CheesterFlexReactor"
			flex_effect.set("is_gauntlet", bool(item[2]))
			flex_effect.position = (item[1] as Vector2) - (joints[effect_bone] as Vector2)
			(art[effect_bone] as Sprite2D).add_child(flex_effect)
			_cheester_flex_effects.append(flex_effect)
	if bool(settings.get("sovereign_idle_aura", false)):
		_sovereign_idle_aura = preload("res://Scripts/Mutants/SovereignIdleAura.gd").new()
		_sovereign_idle_aura.name = "SovereignIdleAura"
		add_child(_sovereign_idle_aura)
		move_child(_sovereign_idle_aura, _art_layer.get_index())
		_sovereign_idle_aura.call("setup", master_size)
		_sovereign_flex_aura = preload("res://Scripts/Mutants/SovereignFlexAura.gd").new()
		_sovereign_flex_aura.name = "SovereignFlexAura"
		add_child(_sovereign_flex_aura)
		move_child(_sovereign_flex_aura, _art_layer.get_index())
		_sovereign_flex_aura.call("setup", master_size)
		if art.has("torso"):
			_sovereign_hurt_crystals = preload("res://Scripts/Mutants/SovereignHurtCrystals.gd").new()
			_sovereign_hurt_crystals.name = "SovereignHurtCrystals"
			_sovereign_hurt_crystals.position = Vector2(411, 355) - (joints["torso"] as Vector2)
			(art["torso"] as Sprite2D).add_child(_sovereign_hurt_crystals)
	if bool(settings.get("warden_idle_mist", false)):
		_warden_idle_mist = preload("res://Scripts/Mutants/WardenIdleMist.gd").new()
		_warden_idle_mist.name = "WardenIdleMist"
		add_child(_warden_idle_mist)
		move_child(_warden_idle_mist, _art_layer.get_index())
		_warden_idle_mist.call("setup", master_size)
		_warden_flex_spirit = preload("res://Scripts/Mutants/WardenFlexSpirit.gd").new()
		_warden_flex_spirit.name = "WardenFlexSpirit"
		add_child(_warden_flex_spirit)
		move_child(_warden_flex_spirit, _art_layer.get_index())
		_warden_flex_spirit.call("setup", master_size)
		if art.has("torso"):
			_warden_hurt_flecks = preload("res://Scripts/Mutants/WardenHurtFlecks.gd").new()
			_warden_hurt_flecks.name = "WardenHurtFlecks"
			_warden_hurt_flecks.position = Vector2(840, 700) - (joints["torso"] as Vector2)
			(art["torso"] as Sprite2D).add_child(_warden_hurt_flecks)
	if bool(settings.get("rift_idle_light", false)):
		var rift_light: Node2D = preload("res://Scripts/Mutants/RiftBellower/IdleLight.gd").new()
		rift_light.name = "RiftIdleLight"
		add_child(rift_light)
		rift_light.call("setup", self)
	player = AnimationPlayer.new()
	player.name = "AnimationPlayer"
	add_child(player)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var library := AnimationLibrary.new()
	for motion_name in motions:
		library.add_animation(str(motion_name), _make_animation(motions[motion_name]))
	player.add_animation_library("", library)
	play("idle", true)
	return true

func _make_animation(spec: Dictionary) -> Animation:
	var animation := Animation.new()
	var fps: float = float(spec.get("fps", 24.0))
	animation.length = float(spec["frames"]) / fps
	animation.step = 1.0 / fps
	animation.loop_mode = Animation.LOOP_LINEAR if bool(spec.get("loop", false)) else Animation.LOOP_NONE
	var poses: Array = spec["poses"]
	for bone_name in bones:
		var bone: Bone2D = bones[bone_name] as Bone2D
		for property_name in ["position", "rotation", "scale"]:
			var track: int = animation.add_track(Animation.TYPE_VALUE)
			animation.track_set_path(track, NodePath(str(get_path_to(bone)) + ":" + property_name))
			animation.track_set_interpolation_type(track, Animation.INTERPOLATION_LINEAR if str(spec.get("interpolation", "cubic")) == "linear" else Animation.INTERPOLATION_CUBIC)
			for pose in poses:
				var channels: Dictionary = pose.get("bones", {}).get(bone_name, {})
				var value: Variant
				match property_name:
					"position": value = bone.rest.origin + _vec(channels.get("move", [0, 0]))
					"rotation": value = deg_to_rad(float(channels.get("angle", 0)))
					"scale": value = _vec(channels.get("scale", [1, 1]))
				animation.track_insert_key(track, float(pose["frame"]) / fps, value)
	return animation

func play(motion_name: String, restart: bool = false, blend_time: float = 0.08) -> void:
	if not motions.has(motion_name) or (state == motion_name and not restart):
		return
	_clear_defeat_visuals()
	state = motion_name
	if _cheester_idle_aura and state != "idle":
		_cheester_idle_aura.call("deactivate")
	elapsed = 0.0
	finished = false
	_impact_sent = false
	var clip: String = state
	if state == "flex":
		var candidates: Array[String] = []
		for variant in motions["flex"].get("variants", ["flex"]):
			var key: String = str(variant)
			# Variants share the public flex duration/state and never emit damage.
			if motions.has(key) and motions[key].get("personality", false) and duration(key) == duration("flex") and key != personality_motion:
				candidates.append(key)
		if not candidates.is_empty():
			clip = candidates[_rng.randi_range(0, candidates.size() - 1)]
		personality_motion = clip
	player.play(clip, blend_time)
	player.advance(0.0)
	if state == "idle":
		_reset_idle_delay()
	_sync_art()
	_update_flame()

func advance(delta: float) -> void:
	if player == null:
		return
	_flame_clock += delta
	if not finished:
		elapsed += delta
		player.advance(delta)
		var spec: Dictionary = motions[state]
		if spec.has("impact") and not _impact_sent and elapsed >= impact_time():
			_impact_sent = true
			impact_reached.emit()
		if not bool(spec.get("loop", false)) and elapsed >= duration(state):
			finished = true
			motion_finished.emit(state)
			# The listener may interrupt or start a new action synchronously.
			if finished and state != "defeat":
				play("idle", true, 0.12)
	if state == "idle" and auto_flex:
		_idle_remaining -= delta
		if _idle_remaining <= 0.0:
			play("flex", true)
	_update_flame()
	_sync_art()
	_update_defeat_visuals()
	if _blink:
		_blink.call("tick", delta, state == "defeat")
	if _glow:
		_glow.call("tick", delta, state == "defeat")
	if _cheester_idle_aura:
		_cheester_idle_aura.call("tick", delta, state == "idle")
	if debug_bones:
		queue_redraw()

func seek_time(seconds: float) -> void:
	elapsed = clampf(seconds, 0.0, duration(state))
	_flame_clock = elapsed
	_update_flame()
	player.seek(elapsed, true)
	_sync_art()
	if state == "defeat":
		finished = elapsed >= duration(state)
	_update_defeat_visuals()
	queue_redraw()

func _update_flame() -> void:
	if _warden_idle_mist:
		_warden_idle_mist.call("sample", state, elapsed)
	if _warden_flex_spirit:
		_warden_flex_spirit.call("sample", state, elapsed)
	if _warden_hurt_flecks:
		_warden_hurt_flecks.call("sample", state, elapsed)
	if _sovereign_idle_aura:
		_sovereign_idle_aura.call("sample", state, elapsed)
	if _sovereign_flex_aura:
		_sovereign_flex_aura.call("sample", state, personality_motion, elapsed)
	if _sovereign_hurt_crystals:
		_sovereign_hurt_crystals.call("sample", state, elapsed)
	if _cheester_hurt_reactor:
		_cheester_hurt_reactor.call("sample", state, elapsed)
	for effect in _cheester_flex_effects:
		effect.call("sample", state, elapsed)
	var cooling: float = smoothstep(0.35, maxf(0.36, duration("defeat") * 0.9), elapsed) if state == "defeat" else 0.0
	# The fire appears after the swallow and fades before the normal pose returns.
	var flare: float = 0.0
	if state == "flex":
		flare = smoothstep(1.75, 2.2, elapsed) * (1.0 - smoothstep(3.05, 3.85, elapsed))
	for material in _flame_materials:
		material.set_shader_parameter("flame_clock", _flame_clock)
		material.set_shader_parameter("flame_strength", 1.0)
		material.set_shader_parameter("cooling", 0.0)
		material.set_shader_parameter("flare", flare)
	for embers in _ember_nodes:
		embers.call("sample", _flame_clock, 0.0 if state == "defeat" else 1.0 + flare)
	if _pyro_idle_field:
		_pyro_idle_field.call("sample", state, elapsed)
	if _pyro_flex_field:
		_pyro_flex_field.call("sample", state, elapsed)
	if _pyro_hurt_field:
		_pyro_hurt_field.call("sample", state, elapsed)
	for effect in _flex_fire_nodes:
		effect.call("sample", _flame_clock, flare)
	var celestial_surge: float = 0.0
	if state.begins_with("attack"):
		celestial_surge = smoothstep(.15, .7, elapsed) * (1.0 - smoothstep(1.15, 1.9, elapsed))
	var celestial_hurt: float = (1.0 - smoothstep(.05, .75, elapsed)) if state == "hurt" else 0.0
	for material in _aether_materials:
		material.set_shader_parameter("hurt", celestial_hurt)
		material.set_shader_parameter("aether_clock", _flame_clock)
		material.set_shader_parameter("fade_out", cooling)
		material.set_shader_parameter("surge", celestial_surge)
	for wisps in _aether_wisps:
		wisps.call("sample", _flame_clock, state, elapsed, duration("defeat"))
	if _aether_idle_field:
		_aether_idle_field.call("sample", state, elapsed)
	if _aether_flex_field:
		_aether_flex_field.call("sample", state, elapsed)
	if _aether_hurt_field:
		_aether_hurt_field.call("sample", state, elapsed)
	if not _aether_wisps.is_empty() and _blink:
		_blink.modulate = Color(1.0, 1.0, 1.0, 1.0 - cooling)
	var shadow_charge: float = 0.0
	if state.begins_with("attack"):
		shadow_charge = smoothstep(.15, .7, elapsed) * (1.0 - smoothstep(1.15, 1.9, elapsed))
	var shadow_hurt: float = (1.0 - smoothstep(.05, .75, elapsed)) if state == "hurt" else 0.0
	for material in _umbra_materials:
		material.set_shader_parameter("shadow_clock", _flame_clock)
		material.set_shader_parameter("fade_out", cooling)
		material.set_shader_parameter("charge", shadow_charge)
		material.set_shader_parameter("hurt", shadow_hurt)
	for wisps in _umbra_wisps:
		wisps.call("sample", _flame_clock, state, elapsed, duration("defeat"))
	if _umbra_idle_field:
		_umbra_idle_field.call("sample", state, elapsed)
	if _umbra_flex_field:
		_umbra_flex_field.call("sample", state, elapsed)
	if _umbra_hurt_field:
		_umbra_hurt_field.call("sample", state, elapsed)
	if not _umbra_wisps.is_empty() and _blink:
		_blink.modulate = Color(1.0, 1.0, 1.0, 1.0 - cooling)
	var reactor_charge: float = 0.0
	if state.begins_with("attack"):
		reactor_charge = smoothstep(.12, .8, elapsed) * (1.0 - smoothstep(1.0, 1.8, elapsed))
	var reactor_hurt: float = (1.0 - smoothstep(.05, .75, elapsed)) if state == "hurt" else 0.0
	var reactor_power: float = 1.0 - cooling
	for material in _mecha_materials:
		material.set_shader_parameter("power_clock", _flame_clock)
		material.set_shader_parameter("power_level", reactor_power)
		material.set_shader_parameter("charge", reactor_charge)
		material.set_shader_parameter("hurt", reactor_hurt)
	for system in _mecha_systems:
		system.call("sample", _flame_clock, state, elapsed, reactor_power)
	if _mecha_idle_field:
		_mecha_idle_field.call("sample", state, elapsed)
	if _mecha_flex_field:
		_mecha_flex_field.call("sample", state, elapsed)
	if _mecha_hurt_field:
		_mecha_hurt_field.call("sample", state, elapsed)
	var prism_charge: float = 0.0
	if state.begins_with("attack"):
		prism_charge = smoothstep(.15, .7, elapsed) * (1.0 - smoothstep(1.15, 1.9, elapsed))
	var prism_hurt: float = (1.0 - smoothstep(.05, .75, elapsed)) if state == "hurt" else 0.0
	var prism_light: float = 1.0 - cooling
	for material in _prism_materials:
		material.set_shader_parameter("prism_clock", _flame_clock)
		material.set_shader_parameter("light_level", prism_light)
		material.set_shader_parameter("charge", prism_charge)
		material.set_shader_parameter("hurt", prism_hurt)
	for system in _prism_systems:
		system.call("sample", _flame_clock, state, elapsed, prism_light)
	if _prism_idle_field:
		_prism_idle_field.call("sample", state, elapsed)
	if _prism_flex_field:
		_prism_flex_field.call("sample", state, elapsed)
	if _prism_hurt_field:
		_prism_hurt_field.call("sample", state, elapsed)
	var grave_charge: float = 0.0
	if state.begins_with("attack"):
		grave_charge = smoothstep(.15, .72, elapsed) * (1.0 - smoothstep(1.25, 2.0, elapsed))
	var grave_hurt: float = (1.0 - smoothstep(.05, .75, elapsed)) if state == "hurt" else 0.0
	var grave_power: float = 1.0 - cooling
	for material in _grave_materials:
		material.set_shader_parameter("grave_clock", _flame_clock)
		material.set_shader_parameter("grave_power", grave_power)
		material.set_shader_parameter("charge", grave_charge)
		material.set_shader_parameter("hurt", grave_hurt)
	for ambience in _grave_ambient:
		ambience.call("sample", _flame_clock, state, elapsed, grave_power)
	if _grave_idle_field:
		_grave_idle_field.call("sample", state, elapsed)
	if _grave_flex_field:
		_grave_flex_field.call("sample", state, elapsed)
	if _grave_hurt_field:
		_grave_hurt_field.call("sample", state, elapsed)
	for aura in _king_ambient:
		aura.call("sample", _flame_clock, state, elapsed, grave_power)
	if _king_idle_field:
		_king_idle_field.call("sample", state, elapsed)
	if _king_flex_field:
		_king_flex_field.call("sample", state, elapsed)
	if _king_hurt_field:
		_king_hurt_field.call("sample", state, elapsed)
	for aura in _cavalier_ambient:
		aura.call("sample", _flame_clock, state, elapsed, grave_power)
	if _cavalier_idle_field:
		_cavalier_idle_field.call("sample", state, elapsed)
	if _cavalier_flex_field:
		_cavalier_flex_field.call("sample", state, elapsed)
	if _cavalier_hurt_field:
		_cavalier_hurt_field.call("sample", state, elapsed)
	var serpent_flare: float = 0.0
	if state == "roar" or state.begins_with("attack"):
		serpent_flare = smoothstep(.2, .9, elapsed) * (1.0 - smoothstep(1.7, 2.9, elapsed))
	var serpent_hurt: float = (1.0 - smoothstep(.05, .75, elapsed)) if state == "hurt" else 0.0
	for material in _serpent_materials:
		material.set_shader_parameter("ember_clock", _flame_clock)
		material.set_shader_parameter("ember_power", 1.0 - cooling)
		material.set_shader_parameter("flare", serpent_flare)
		material.set_shader_parameter("hurt", serpent_hurt)
	for ember in _serpent_ambient:
		ember.call("sample", _flame_clock, state, elapsed, 1.0 - cooling)
	if is_instance_valid(_diver_ambient):
		_diver_ambient.call("sample", _flame_clock, state, elapsed, 1.0 - cooling)
	if _diver_idle_field:
		_diver_idle_field.call("sample", state, elapsed)
	if _diver_flex_field:
		_diver_flex_field.call("sample", state, elapsed)
	if _diver_hurt_field:
		_diver_hurt_field.call("sample", state, elapsed)
	for material in _crow_materials:
		material.set_shader_parameter("reactor_clock", _flame_clock)
	for effect in _crow_ambient:
		# Tie the idle vent beat to the idle pose, while preserving the continuous
		# reactor clock for the core/eye and other animation states.
		var effect_clock: float = elapsed if state == "idle" and str(effect.get("mode")) == "vent" else _flame_clock
		effect.call("sample", effect_clock, state, elapsed)
	if _crow_idle_field:
		_crow_idle_field.call("sample", state, elapsed)
	if _serpent_idle_field:
		_serpent_idle_field.call("sample", state, elapsed)
	if _serpent_flex_cinder:
		_serpent_flex_cinder.call("sample", state, elapsed)
	if _serpent_hurt_sparks:
		_serpent_hurt_sparks.call("sample", state, elapsed)
	for material in _water_materials:
		material.set_shader_parameter("water_clock", _flame_clock)
		material.set_shader_parameter("dissolve", cooling)
	if _terra_idle_field:
		_terra_idle_field.call("sample", state, elapsed)
	if _terra_flex_field:
		_terra_flex_field.call("sample", state, elapsed)
	if _terra_hurt_field:
		_terra_hurt_field.call("sample", state, elapsed)
	if _terra_ambient:
		_terra_ambient.call("sample", _flame_clock, state, elapsed)
	if _terra_pebble:
		_terra_pebble.call("sample", _flame_clock, state, elapsed)
	if _aqua_idle_field:
		_aqua_idle_field.call("sample", state, elapsed)
	if _aqua_flex_field:
		_aqua_flex_field.call("sample", state, elapsed)
	if _aqua_hurt_field:
		_aqua_hurt_field.call("sample", state, elapsed)
	if _water_ambient:
		_water_ambient.call("sample", _flame_clock, state, elapsed, duration("defeat"))
		if _blink:
			_blink.modulate = Color(1.0, 1.0, 1.0, 1.0 - cooling)

func duration(motion_name: String) -> float:
	var spec: Dictionary = motions.get(motion_name, {})
	return float(spec.get("frames", 1)) / float(spec.get("fps", 24))

func impact_time() -> float:
	var spec: Dictionary = motions.get(state if state.begins_with("attack") else "attack", {})
	return float(spec.get("impact", 8)) / float(spec.get("fps", 24))

func _sync_art() -> void:
	if not _joint_support.is_empty():
		queue_redraw()
	var inverse: Transform2D = global_transform.affine_inverse()
	for bone_name in art:
		(art[bone_name] as Sprite2D).transform = inverse * (bones[bone_name] as Bone2D).global_transform
	if is_instance_valid(_serpent_idle_surface) and _serpent_idle_material:
		var idle_visible: bool = state in ["idle", "flex", "attack_pyro", "attack_umbra", "attack_aether", "attack_terra", "hurt"]
		_art_layer.visible = not idle_visible
		_serpent_idle_surface.visible = idle_visible
		if idle_visible:
			var serpent_root: Transform2D = inverse * (bones["root"] as Bone2D).global_transform
			_serpent_idle_surface.transform = serpent_root * Transform2D(0.0, Vector2(-master_size.x * .5, -master_size.y))
			_serpent_idle_material.set_shader_parameter("mid_wave", (bones["body_3"] as Bone2D).rotation)
			_serpent_idle_material.set_shader_parameter("tail_wave", (bones["tail"] as Bone2D).rotation)
			_serpent_idle_material.set_shader_parameter("head_wave", (bones["neck"] as Bone2D).rotation)
			if is_instance_valid(_serpent_flex_cinder):
				# Invert the same bounded UV displacement at the estimated snout.
				var source := Vector2(1145.0, 310.0) / master_size
				var display := source
				var mid: float = (bones["body_3"] as Bone2D).rotation
				var tail: float = (bones["tail"] as Bone2D).rotation
				var head: float = (bones["neck"] as Bone2D).rotation
				for step in range(6):
					var m: float = exp(-pow((display.x - .48) / .28, 2.0))
					var t: float = exp(-pow((display.x - .14) / .19, 2.0))
					var h: float = exp(-pow((display.x - .83) / .20, 2.0))
					display = source + Vector2(m * mid * .10 + t * tail * .09 + h * head * .08, m * mid * .10 + t * tail * .08 - h * head * .08)
				_serpent_flex_cinder.position = serpent_root * (display * master_size - Vector2(master_size.x * .5, master_size.y))
				if is_instance_valid(_serpent_hurt_sparks):
					_serpent_hurt_sparks.position = _serpent_flex_cinder.position
	if is_instance_valid(_crow_surface) and _crow_surface_material:
		var root_pose: Transform2D = inverse * (bones["root"] as Bone2D).global_transform
		_crow_surface.transform = root_pose * Transform2D(0.0, Vector2(-master_size.x * .5, -master_size.y))
		var surface_angles := {
			"torso_angle": (bones["torso"] as Bone2D).rotation,
			"head_angle": (bones["head"] as Bone2D).rotation,
			"pack_angle": (bones["pack"] as Bone2D).rotation,
			"left_arm_angle": (bones["arm_l"] as Bone2D).rotation + (bones["forearm_l"] as Bone2D).rotation,
			"right_arm_angle": (bones["arm_r"] as Bone2D).rotation + (bones["forearm_r"] as Bone2D).rotation,
			"left_claw_angle": (bones["claws_l"] as Bone2D).rotation,
			"right_claw_angle": (bones["claws_r"] as Bone2D).rotation,
		}
		_crow_surface_material.set_shader_parameter("reactor_clock", _flame_clock)
		var power_charge: float = 0.0
		if state.begins_with("attack"):
			power_charge = smoothstep(.15, 1.05, elapsed) * (1.0 - smoothstep(1.9, 3.2, elapsed))
		elif state == "hurt":
			power_charge = 1.0 - smoothstep(.08, .9, elapsed)
		elif state == "defeat":
			power_charge = smoothstep(.25, .8, elapsed) * (1.0 - smoothstep(1.25, 2.3, elapsed))
		_crow_surface_material.set_shader_parameter("shutdown", smoothstep(1.8, 4.0, elapsed) if state == "defeat" else 0.0)
		_crow_surface_material.set_shader_parameter("power_charge", power_charge)
		for parameter in surface_angles:
			_crow_surface_material.set_shader_parameter(parameter, surface_angles[parameter])
		for effect in _crow_ambient:
			if effect.has_meta("crow_parent"):
				var offset: Vector2 = effect.get_meta("crow_offset")
				var joint: Vector2 = effect.get_meta("crow_joint")
				effect.position = root_pose * CROW_SURFACE_MAPPER.map_point(joint + offset, master_size, surface_angles)
		if is_instance_valid(_crow_flex):
			_crow_flex.call("sample_surface", personality_motion if state == "flex" else state, elapsed, master_size, surface_angles, root_pose)
		if is_instance_valid(_crow_defeat):
			var reactor_point: Vector2 = root_pose * CROW_SURFACE_MAPPER.map_point(Vector2(340, 220), master_size, surface_angles)
			_crow_defeat.call("sample", "idle" if state == "defeat" else state, elapsed, reactor_point)
	elif is_instance_valid(_crow_flex):
		_crow_flex.call("sample", state, elapsed, art)
	if _mouth:
		_mouth.queue_redraw()

func _update_defeat_visuals() -> void:
	if state != "defeat":
		return
	if _ash_defeat == null:
		# Keep each direct visual child's exact original tint for revival. This
		# also covers continuous-surface mutants and their ambient child effects.
		_defeat_canvas_modulates.clear()
		for child in get_children():
			if child is CanvasItem:
				var canvas: CanvasItem = child as CanvasItem
				_defeat_canvas_modulates[child] = {"modulate": canvas.modulate, "visible": canvas.visible}
				# Suppress identity-specific ambient/defeat extras during the shared
				# effect, while keeping the body and its control skeleton intact.
				if child != _art_layer and child != _crow_surface and child != skeleton:
					canvas.hide()
		_ash_defeat = preload("res://Scripts/Mutants/RigAshDefeat.gd").new()
		_ash_defeat.name = "SharedAshDefeat"
		add_child(_ash_defeat)
		_ash_defeat.setup(master_size)
	var age: float = clampf(elapsed, 0.0, duration("defeat"))
	var fade: float = 1.0 - smoothstep(0.22, 0.72, age)
	var darken: float = smoothstep(0.12, 0.60, age)
	for child in _defeat_canvas_modulates:
		if is_instance_valid(child):
			var original: Color = (_defeat_canvas_modulates[child] as Dictionary)["modulate"]
			var tint: Color = original.lerp(original * Color(0.38, 0.38, 0.38, 1.0), darken)
			tint.a = original.a * fade
			(child as CanvasItem).modulate = tint
	_ash_defeat.sample(age)
	queue_redraw()

func _clear_defeat_visuals() -> void:
	for child in _defeat_canvas_modulates:
		if is_instance_valid(child):
			var saved: Dictionary = _defeat_canvas_modulates[child]
			(child as CanvasItem).modulate = saved["modulate"]
			(child as CanvasItem).visible = bool(saved["visible"])
	_defeat_canvas_modulates.clear()
	if is_instance_valid(_ash_defeat):
		_ash_defeat.free()
	_ash_defeat = null
	if defeat_debris != null:
		defeat_debris.free()
		defeat_debris = null
	if _art_layer:
		_art_layer.show()
	queue_redraw()

func refresh_defeat_presentation() -> void:
	# Studio source/runtime cut comparison must recapture the chosen art.
	_clear_defeat_visuals()
	_update_defeat_visuals()

func randomize_idle_phase() -> void:
	if state == "idle":
		seek_time(_rng.randf_range(0.0, duration("idle")))

func _reset_idle_delay() -> void:
	_idle_remaining = _rng.randf_range(4.0, 9.0)

func _draw() -> void:
	# Dark articulated under-armor bridges are BEHIND the cutout paint. They
	# cover rotating sockets, not the face, weapon edge or silhouette as a whole.
	if state != "defeat" and defeat_debris == null and not is_instance_valid(_crow_surface) and not (is_instance_valid(_serpent_idle_surface) and state in ["idle", "flex", "attack_pyro", "attack_umbra", "attack_aether", "attack_terra", "hurt"]):
		for bone_name in _joint_support:
			if bones.has(bone_name):
				var point: Vector2 = to_local((bones[bone_name] as Bone2D).global_position)
				var radius: float = float(_joint_support[bone_name])
				draw_circle(point, radius, Color("100f1c"))
				draw_circle(point + Vector2(-2, -2), radius * 0.82, Color("343044"))
	if not debug_bones or skeleton == null or defeat_debris != null:
		return
	for bone_name in bones:
		var bone: Bone2D = bones[bone_name] as Bone2D
		var point: Vector2 = to_local(bone.global_position)
		draw_circle(point, 9, Color.CYAN)
		if bone.get_parent() is Bone2D:
			draw_line(to_local((bone.get_parent() as Bone2D).global_position), point, Color(0.2, 1, 1, 0.7), 4)

func socket_at(motion_name: String, seconds: float, bone_name: String, point: Vector2 = Vector2.ZERO) -> Vector2:
	# Sample the actual Animation tracks without seeking/mutating the live actor.
	# Trails and choreography therefore match linear/cubic runtime interpolation,
	# including a backward scrub, a skipped frame or mirrored/scaled fighter.
	if player == null or not bones.has(bone_name) or not player.has_animation(motion_name):
		return Vector2.ZERO
	var animation: Animation = player.get_animation(motion_name)
	if not _socket_tracks.has(motion_name):
		var tracks: Dictionary = {}
		for name in bones:
			var path: String = str(get_path_to(bones[name]))
			tracks[name] = [animation.find_track(NodePath(path + ":position"), Animation.TYPE_VALUE), animation.find_track(NodePath(path + ":rotation"), Animation.TYPE_VALUE), animation.find_track(NodePath(path + ":scale"), Animation.TYPE_VALUE)]
		_socket_tracks[motion_name] = tracks
	if is_instance_valid(_serpent_idle_surface) and motion_name in ["attack_pyro", "attack_umbra", "attack_aether", "attack_terra"] and bone_name == "jaw":
		# The hidden jaw cutout is not the rendered mouth; invert the shader at
		# arbitrary requested time, using the original jaw joint and tip.
		var at: float = clampf(seconds, 0.0, animation.length)
		var all_tracks: Dictionary = _socket_tracks[motion_name]
		var mid: float = _crow_rotation_at(animation, all_tracks, "body_3", at)
		var tail: float = _crow_rotation_at(animation, all_tracks, "tail", at)
		var head: float = _crow_rotation_at(animation, all_tracks, "neck", at)
		var source: Vector2 = (Vector2(1042.0, 320.0) + point) / master_size
		var display: Vector2 = source
		for step in range(6):
			var m: float = exp(-pow((display.x - .48) / .28, 2.0))
			var t: float = exp(-pow((display.x - .14) / .19, 2.0))
			var h: float = exp(-pow((display.x - .83) / .20, 2.0))
			display = source + Vector2(m * mid * .10 + t * tail * .09 + h * head * .08, m * mid * .10 + t * tail * .08 - h * head * .08)
		var root_tracks: Array = all_tracks["root"]
		var root_position: Vector2 = animation.value_track_interpolate(int(root_tracks[0]), at)
		var root_angle: float = float(animation.value_track_interpolate(int(root_tracks[1]), at))
		var root_scale: Vector2 = animation.value_track_interpolate(int(root_tracks[2]), at)
		var root_pose := Transform2D(root_angle, root_scale, 0.0, root_position)
		return root_pose * (display * master_size - Vector2(master_size.x * .5, master_size.y))
	if is_instance_valid(_crow_surface) and _crow_master_joints.has(bone_name):
		# Sample the *rendered* surface, not a hidden independently rotated part.
		# This is evaluated at arbitrary time without mutating the live pose.
		var at: float = clampf(seconds, 0.0, animation.length)
		var all_tracks: Dictionary = _socket_tracks[motion_name]
		var angles := {
			"torso_angle": _crow_rotation_at(animation, all_tracks, "torso", at),
			"head_angle": _crow_rotation_at(animation, all_tracks, "head", at),
			"pack_angle": _crow_rotation_at(animation, all_tracks, "pack", at),
			"left_arm_angle": _crow_rotation_at(animation, all_tracks, "arm_l", at) + _crow_rotation_at(animation, all_tracks, "forearm_l", at),
			"right_arm_angle": _crow_rotation_at(animation, all_tracks, "arm_r", at) + _crow_rotation_at(animation, all_tracks, "forearm_r", at),
			"left_claw_angle": _crow_rotation_at(animation, all_tracks, "claws_l", at),
			"right_claw_angle": _crow_rotation_at(animation, all_tracks, "claws_r", at),
		}
		var root_tracks: Array = all_tracks["root"]
		var root_position: Vector2 = animation.value_track_interpolate(int(root_tracks[0]), at)
		var root_angle: float = float(animation.value_track_interpolate(int(root_tracks[1]), at))
		var root_scale: Vector2 = animation.value_track_interpolate(int(root_tracks[2]), at)
		var root_pose := Transform2D(root_angle, root_scale, 0.0, root_position)
		return root_pose * CROW_SURFACE_MAPPER.map_point((_crow_master_joints[bone_name] as Vector2) + point, master_size, angles)
	var chain: Array[Bone2D] = []
	var bone: Bone2D = bones[bone_name]
	while bone != null:
		chain.push_front(bone)
		bone = bone.get_parent() as Bone2D
	var transform := Transform2D.IDENTITY
	for link in chain:
		var tracks: Array = _socket_tracks[motion_name][str(link.name)]
		var at: float = clampf(seconds, 0, animation.length)
		var point_position: Vector2 = animation.value_track_interpolate(int(tracks[0]), at)
		var angle: float = float(animation.value_track_interpolate(int(tracks[1]), at))
		var size: Vector2 = animation.value_track_interpolate(int(tracks[2]), at)
		transform = transform * Transform2D(angle, size, 0, point_position)
	return transform * point

func _crow_rotation_at(animation: Animation, tracks: Dictionary, bone_name: String, at: float) -> float:
	var track_ids: Array = tracks[bone_name]
	return float(animation.value_track_interpolate(int(track_ids[1]), at))

static func portrait() -> AtlasTexture:
	var result := AtlasTexture.new()
	result.atlas = load(MASTER) as Texture2D
	result.region = Rect2(960, 0, 740, 690)
	return result

static func _vec(value: Array) -> Vector2:
	return Vector2(float(value[0]), float(value[1]))
