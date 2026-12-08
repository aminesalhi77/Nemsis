extends Node2D
class_name Obstacle

signal cleared(obstacle: Obstacle, cell: Vector2i)

const BLACK_KEY_SHADER_PATH: String = "res://Scripts/Shaders/BlackKeyAlpha.gdshader"

const OBSTACLE_TEXTURES: Array[String] = [
	"res://Assets/Environment/Obstacles/Obstacle_RockPile.png",
	"res://Assets/Environment/Obstacles/Obstacle_LeafyTree.png",
	"res://Assets/Environment/Obstacles/Obstacle_CrystalCluster.png",
	"res://Assets/Environment/Obstacles/Obstacle_WoodenStump.png"
]

enum ObstacleType {
	ROCK = 0,
	TREE = 1,
	CRYSTAL = 2,
	STUMP = 3
}

@export var obstacle_type: ObstacleType = ObstacleType.ROCK
@export var clear_cost: int = 50
@export var has_assigned_type: bool = false

var grid_position: Vector2i = Vector2i.ZERO
var _is_clearing: bool = false
var _sprite: Sprite2D = null
static var _chroma_mat: ShaderMaterial = null

func get_display_name() -> String:
	match obstacle_type:
		ObstacleType.ROCK:
			return "Ancient Rock Pile"
		ObstacleType.TREE:
			return "Lush Grove Tree"
		ObstacleType.CRYSTAL:
			return "Arcane Crystal Cluster"
		ObstacleType.STUMP:
			return "Elder Wooden Stump"
	return "Sanctuary Obstacle"

func pick_random_obstacle_type() -> void:
	obstacle_type = randi_range(0, OBSTACLE_TEXTURES.size() - 1) as ObstacleType
	has_assigned_type = true

func setup(type: ObstacleType, cell: Vector2i, world_pos: Vector2) -> void:
	obstacle_type = clampi(int(type), 0, OBSTACLE_TEXTURES.size() - 1) as ObstacleType
	has_assigned_type = true
	grid_position = cell
	position = world_pos
	z_index = cell.x + cell.y + 1
	_setup_obstacle_sprite()
	queue_redraw()

static func _needs_runtime_key(tex: Texture2D) -> bool:
	var img: Image = tex.get_image()
	if img == null or img.is_empty():
		return false
	var probe: Color = img.get_pixel(2, 2)
	return probe.a > 0.5 and probe.r > 0.8 and probe.b > 0.8 and probe.g < 0.25

func _setup_obstacle_sprite() -> void:
	# Obstacle art is alpha-baked offline (Scripts/tools/bake_mutant_sheets.py).
	# The shader is only attached for art that still carries a magenta background.
	_chroma_mat = null

	var tex_idx: int = clampi(int(obstacle_type), 0, OBSTACLE_TEXTURES.size() - 1)
	var tex_path: String = OBSTACLE_TEXTURES[tex_idx]
	if not ResourceLoader.exists(tex_path):
		return

	var tex: Texture2D = load(tex_path) as Texture2D
	if not tex:
		return
	if _needs_runtime_key(tex):
		if not _chroma_mat and ResourceLoader.exists(BLACK_KEY_SHADER_PATH):
			var shd: Shader = load(BLACK_KEY_SHADER_PATH) as Shader
			if shd:
				_chroma_mat = ShaderMaterial.new()
				_chroma_mat.shader = shd

	if not _sprite:
		_sprite = get_node_or_null("ObstacleSprite") as Sprite2D
		if not _sprite:
			_sprite = Sprite2D.new()
			_sprite.name = "ObstacleSprite"
			add_child(_sprite)

	_sprite.centered = true
	_sprite.texture = tex
	if _chroma_mat:
		_sprite.material = _chroma_mat

	# Scale cleanly to a crisp isometric 1x1 CoC obstacle footprint and anchor base to (0, 6)
	var target_height: float = 78.0 if obstacle_type == ObstacleType.TREE else (68.0 if obstacle_type == ObstacleType.CRYSTAL else 56.0)
	var tex_h: float = maxf(1.0, float(tex.get_height()))
	var s: float = target_height / tex_h
	_sprite.scale = Vector2(s, s)
	_sprite.offset = Vector2(0.0, -tex_h * 0.44)

func clear_obstacle() -> void:
	if _is_clearing:
		return
	_is_clearing = true

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	tw.tween_property(self, "scale", Vector2(1.25, 0.4), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func():
		cleared.emit(self, grid_position)
		queue_free()
	)

func _draw() -> void:
	# Subtle ground shadow ellipse beneath every obstacle
	var pts := PackedVector2Array()
	for i in range(16):
		var ang: float = (TAU * float(i)) / 16.0
		pts.append(Vector2(cos(ang) * 19.0, sin(ang) * 9.5 + 3.0))
	draw_colored_polygon(pts, Color(0.0, 0.0, 0.0, 0.28))

	# Fallback procedural geometry only if texture wasn't available
	if not _sprite or not _sprite.texture:
		draw_circle(Vector2(0, -18), 14.0, Color("3c9445"))
