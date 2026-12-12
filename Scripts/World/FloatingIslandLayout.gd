extends RefCounted
## One shared provisional layout for the art prototype and future live map.
## Art coordinates refer to the 1244x864 candidate (the x2 texture is drawn at
## half size). Global origins namespace islands and are not old save positions.
static func grids() -> Array:
	return [
		{"id": "upper_left", "global_origin": Vector2i(0, 0), "origin": Vector2(369, 125), "axis_x": Vector2(18, 9), "axis_y": Vector2(-18, 9), "size": Vector2i(8, 8)},
		{"id": "front", "global_origin": Vector2i(20, 0), "origin": Vector2(595, 378), "axis_x": Vector2(18, 9), "axis_y": Vector2(-18, 9), "size": Vector2i(8, 8)},
		{"id": "right", "global_origin": Vector2i(40, 0), "origin": Vector2(898, 285), "axis_x": Vector2(18, 9), "axis_y": Vector2(-18, 9), "size": Vector2i(7, 7)}
	]
