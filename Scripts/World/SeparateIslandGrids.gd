extends RefCounted
## Visual-independent local grid helpers. One dictionary entry per island:
## {"id": String, "origin": Vector2, "axis_x": Vector2, "axis_y": Vector2,
##  "size": Vector2i}. The origin is the top vertex of cell (0, 0).
## These helpers do not select map boundaries, modify saves, or create nodes.

static func layout_valid(islands: Array) -> bool:
	if islands.is_empty():
		return false
	var ids: Dictionary = {}
	for island: Variant in islands:
		if not island is Dictionary:
			return false
		if not (island.get("id") is String and island.get("origin") is Vector2 and island.get("axis_x") is Vector2 and island.get("axis_y") is Vector2 and island.get("size") is Vector2i):
			return false
		var id: String = island["id"]
		var size: Vector2i = island["size"]
		var axis_x: Vector2 = island["axis_x"]
		var axis_y: Vector2 = island["axis_y"]
		if id.is_empty() or ids.has(id) or size.x <= 0 or size.y <= 0 or absf(axis_x.cross(axis_y)) < 0.001:
			return false
		# Optional whitelist supports irregular grass boundaries. Omitted means
		# the full rectangle is available; an empty whitelist means no cells.
		if island.has("allowed_cells"):
			if not island["allowed_cells"] is Dictionary:
				return false
			for cell: Variant in island["allowed_cells"]:
				if not cell is Vector2i or island["allowed_cells"][cell] != true:
					return false
				if cell.x < 0 or cell.y < 0 or cell.x >= size.x or cell.y >= size.y:
					return false
		ids[id] = true
	return true

static func footprint_fits(origin: Vector2i, size: Vector2i, island_size: Vector2i) -> bool:
	return size.x > 0 and size.y > 0 and origin.x >= 0 and origin.y >= 0 and origin.x + size.x <= island_size.x and origin.y + size.y <= island_size.y

## Check both the rectangle and any explicitly approved cells. Every footprint
## cell must be whitelisted; a missing cell can represent water, an edge or path.
static func island_allows(island: Dictionary, origin: Vector2i, size: Vector2i) -> bool:
	if not footprint_fits(origin, size, island["size"]):
		return false
	if not island.has("allowed_cells"):
		return true
	var allowed: Dictionary = island["allowed_cells"]
	for x in range(origin.x, origin.x + size.x):
		for y in range(origin.y, origin.y + size.y):
			if not allowed.has(Vector2i(x, y)):
				return false
	return true

static func cell_corner(island: Dictionary, local_cell: Vector2i) -> Vector2:
	var origin: Vector2 = island["origin"]
	var axis_x: Vector2 = island["axis_x"]
	var axis_y: Vector2 = island["axis_y"]
	return origin + axis_x * float(local_cell.x) + axis_y * float(local_cell.y)

## Empty result for no hit or ambiguous overlapping grid projections. The latter
## must be corrected during calibration instead of choosing an arbitrary island.
static func locate_point(point: Vector2, islands: Array) -> Dictionary:
	if not layout_valid(islands):
		return {}
	return locate_point_validated(point, islands)

## Only for callers retaining a previously validated private copy.
static func locate_point_validated(point: Vector2, islands: Array) -> Dictionary:
	var result: Dictionary = {}
	for island: Dictionary in islands:
		var grid_origin: Vector2 = island["origin"]
		var delta: Vector2 = point - grid_origin
		var axis_x: Vector2 = island["axis_x"]
		var axis_y: Vector2 = island["axis_y"]
		var determinant: float = axis_x.cross(axis_y)
		var local_x: float = delta.cross(axis_y) / determinant
		var local_y: float = axis_x.cross(delta) / determinant
		var cell := Vector2i(floori(local_x), floori(local_y))
		if island_allows(island, cell, Vector2i.ONE):
			if not result.is_empty():
				return {}
			result = {"island_id": island["id"], "cell": cell}
	return result

## Occupancy is namespaced per island ID; the same local cell on another island
## is independent. This is a read-only query and requires a complete footprint.
static func can_place(island_id: String, origin: Vector2i, size: Vector2i, islands: Array, occupied_by_island: Dictionary) -> bool:
	if not layout_valid(islands):
		return false
	for island: Dictionary in islands:
		if island["id"] != island_id:
			continue
		if not island_allows(island, origin, size):
			return false
		var occupied: Variant = occupied_by_island.get(island_id, {})
		if not occupied is Dictionary:
			return false
		for x in range(origin.x, origin.x + size.x):
			for y in range(origin.y, origin.y + size.y):
				if occupied.has(Vector2i(x, y)):
					return false
		return true
	return false
