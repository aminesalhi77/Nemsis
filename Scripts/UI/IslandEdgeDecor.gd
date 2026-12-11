extends Node2D
## Purely cosmetic ring. No BuildingManager, RNG singleton, save or input access.
const TREE_WIND: Script = preload("res://Scripts/UI/TreeWind.gd")
const TEXTURES: Array[String] = [
	"res://Assets/Environment/Decorations/Edge_Pine_Tree.png",
	"res://Assets/Environment/Decorations/Env_Crystal_Cluster.png",
	"res://Assets/Environment/Decorations/Edge_Mossy_Rock.png"
]

func rebuild(radius: int, tile: Vector2) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var textures: Array[Texture2D] = []
	for path in TEXTURES:
		textures.append(load(path) as Texture2D)
	var rng := RandomNumberGenerator.new()
	rng.seed = 470113
	var edge: int = radius + 1
	# Unique perimeter cells, sorted by screen Y for stable painter ordering.
	var cells: Array[Vector2i] = []
	for x in range(-edge, edge + 1):
		for y in range(-edge, edge + 1):
			if maxi(absi(x), absi(y)) == edge:
				cells.append(Vector2i(x, y))
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.x + a.y < b.x + b.y if a.x + a.y != b.x + b.y else a.x < b.x
	)
	# Evenly sample the whole perimeter rather than stopping halfway round.
	# A fixed ceiling keeps the decorative node count bounded on large maps.
	var count: int = mini(cells.size(), 100)
	var i: int = 0
	while i < count:
		var sample: int = int(float(i) * float(cells.size()) / float(count))
		var cell: Vector2i = cells[sample]
		# Pines dominate the silhouette; low rocks maintain visibility in front.
		var front: bool = cell.x + cell.y > edge * 0.5
		var kind: int = 2 if front else 0
		if i % 11 == 0:
			kind = 1
		elif i % 3 == 0:
			kind = 2
		var prop := Sprite2D.new()
		prop.name = "EdgeDecor_%d_%d" % [cell.x, cell.y]
		prop.texture = textures[kind]
		# Offset puts the root, not the sprite centre, onto the perimeter.
		prop.centered = false
		prop.offset = Vector2(-prop.texture.get_width() * 0.5, -prop.texture.get_height())
		var height: float = tile.x * float([2.1, 1.05, 0.65][kind]) * rng.randf_range(0.85, 1.12)
		prop.scale = Vector2.ONE * height / prop.texture.get_height()
		prop.position = Vector2((cell.x - cell.y) * tile.x * 0.5, (cell.x + cell.y) * tile.y * 0.5)
		prop.flip_h = rng.randf() > 0.5
		if kind == 0:
			prop.set_script(TREE_WIND)
		add_child(prop)
		i += 1
