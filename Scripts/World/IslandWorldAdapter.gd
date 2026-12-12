extends RefCounted
## Translates one globally-addressed cell space to separate island-local grids.
## Coordinates are configuration, not a save migration or an active map.
const Grids = preload("res://Scripts/World/SeparateIslandGrids.gd")
var _islands: Array = []

func configure(islands: Array) -> bool:
	if not Grids.layout_valid(islands):
		return false
	var ranges: Array[Rect2i] = []
	for island: Dictionary in islands:
		if not island.get("global_origin") is Vector2i:
			return false
		var region := Rect2i(island["global_origin"], island["size"])
		for other: Rect2i in ranges:
			if region.intersects(other):
				return false
		ranges.append(region)
	_islands = islands.duplicate(true)
	return true

## All empty results are invalid cells/gaps; no numeric sentinel is required.
func global_to_local(global_cell: Vector2i) -> Dictionary:
	for island: Dictionary in _islands:
		var base: Vector2i = island["global_origin"]
		var local: Vector2i = global_cell - base
		if Grids.island_allows(island, local, Vector2i.ONE):
			return {"island_id": island["id"], "cell": local}
	return {}

func local_to_global(island_id: String, cell: Vector2i) -> Dictionary:
	for island: Dictionary in _islands:
		if island["id"] == island_id and Grids.island_allows(island, cell, Vector2i.ONE):
			var base: Vector2i = island["global_origin"]
			return {"cell": base + cell}
	return {}

func art_to_global(art_point: Vector2) -> Dictionary:
	var local: Dictionary = Grids.locate_point_validated(art_point, _islands)
	if local.is_empty():
		return {}
	return local_to_global(local["island_id"], local["cell"])

## Existing WorldMap.map_to_world uses tile CENTERS, not top diamond corners.
func global_to_art_center(global_cell: Vector2i) -> Dictionary:
	var local: Dictionary = global_to_local(global_cell)
	if local.is_empty():
		return {}
	for island: Dictionary in _islands:
		if island["id"] == local["island_id"]:
			var axis_x: Vector2 = island["axis_x"]
			var axis_y: Vector2 = island["axis_y"]
			return {"point": Grids.cell_corner(island, local["cell"]) + (axis_x + axis_y) * 0.5}
	return {}

## Extrapolate from a valid start tile, allowing a red ghost footprint to
## extend beyond its island while keeping its preview visually anchored.
func footprint_art_corner(global_origin: Vector2i, offset: Vector2i) -> Dictionary:
	var local: Dictionary = global_to_local(global_origin)
	if local.is_empty():
		return {}
	for island: Dictionary in _islands:
		if island["id"] == local["island_id"]:
			return {"point": Grids.cell_corner(island, local["cell"] + offset)}
	return {}

func footprint_fits(global_origin: Vector2i, size: Vector2i) -> bool:
	var local: Dictionary = global_to_local(global_origin)
	if local.is_empty():
		return false
	for island: Dictionary in _islands:
		if island["id"] == local["island_id"]:
			return Grids.island_allows(island, local["cell"], size)
	return false
