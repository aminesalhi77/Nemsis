extends Node2D
## Prototype-only visual guides and temporary markers, not real buildings.
const Grids = preload("res://Scripts/World/SeparateIslandGrids.gd")
var islands: Array = []
var occupied_by_island: Dictionary = {}
var preview: Dictionary = {}
var preview_size: Vector2i = Vector2i.ONE
var preview_valid: bool = false
var placement_active: bool = false

func _tile_points(island: Dictionary, cell: Vector2i) -> PackedVector2Array:
	return PackedVector2Array([
		Grids.cell_corner(island, cell),
		Grids.cell_corner(island, cell + Vector2i.RIGHT),
		Grids.cell_corner(island, cell + Vector2i.ONE),
		Grids.cell_corner(island, cell + Vector2i.DOWN)
	])

func _outline(points: PackedVector2Array, color: Color) -> void:
	var closed: PackedVector2Array = points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, color, 1.0, true)

func _draw() -> void:
	for island: Dictionary in islands:
		var island_id: String = island["id"]
		var size: Vector2i = island["size"]
		var occupied: Dictionary = occupied_by_island.get(island_id, {})
		for x in range(size.x):
			for y in range(size.y):
				var cell := Vector2i(x, y)
				if not Grids.island_allows(island, cell, Vector2i.ONE):
					continue
				var points: PackedVector2Array = _tile_points(island, cell)
				if occupied.has(cell):
					draw_colored_polygon(points, Color(0.30, 0.55, 0.95, 0.42))
				if placement_active:
					_outline(points, Color(0.67, 0.87, 1.0, 0.34))
		if not placement_active or preview.get("island_id", "") != island_id:
			continue
		var origin: Vector2i = preview["cell"]
		var col := Color(0.24, 0.93, 0.43, 0.40) if preview_valid else Color(1.0, 0.22, 0.20, 0.45)
		for x in range(origin.x, origin.x + preview_size.x):
			for y in range(origin.y, origin.y + preview_size.y):
				var points: PackedVector2Array = _tile_points(island, Vector2i(x, y))
				draw_colored_polygon(points, col)
				_outline(points, Color(col.r, col.g, col.b, 0.9))
