extends Node2D
## Prototype-only visual guides, not placement controls or gameplay rules.
const Grids = preload("res://Scripts/World/SeparateIslandGrids.gd")
var islands: Array = []

func _draw() -> void:
	for island: Dictionary in islands:
		var size: Vector2i = island["size"]
		for x in range(size.x):
			for y in range(size.y):
				var origin := Vector2i(x, y)
				if not Grids.island_allows(island, origin, Vector2i.ONE):
					continue
				var points := PackedVector2Array([
					Grids.cell_corner(island, origin),
					Grids.cell_corner(island, origin + Vector2i.RIGHT),
					Grids.cell_corner(island, origin + Vector2i.ONE),
					Grids.cell_corner(island, origin + Vector2i.DOWN),
					Grids.cell_corner(island, origin)
				])
				draw_polyline(points, Color(0.67, 0.87, 1.0, 0.34), 1.0, true)
