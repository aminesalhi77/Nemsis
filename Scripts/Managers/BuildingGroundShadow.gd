extends Node2D
## Soft visual contact shadow, drawn in building-local world units.
## No collision, input, gameplay state, or save data.
var half_extents: Vector2 = Vector2(48.0, 18.0)

func configure(footprint: Vector2i, tile_size: Vector2, visual_scale: float = 1.0) -> void:
	var width: float = float(maxi(1, footprint.x))
	var height: float = float(maxi(1, footprint.y))
	# Building origin is anchored at the bottom tip of its isometric footprint.
	position = Vector2((height - width) * tile_size.x * 0.25, -(width + height) * tile_size.y * 0.25)
	half_extents = Vector2((width + height) * tile_size.x * 0.25 * 0.84, (width + height) * tile_size.y * 0.25 * 0.72) * maxf(0.0, visual_scale)
	queue_redraw()

func _draw() -> void:
	# Layered ellipses, no texture or per-frame update. Darker toward contact.
	draw_set_transform(Vector2.ZERO, 0.0, half_extents)
	draw_circle(Vector2.ZERO, 1.0, Color(0.025, 0.025, 0.05, 0.055))
	draw_circle(Vector2.ZERO, 0.80, Color(0.025, 0.025, 0.05, 0.08))
	draw_circle(Vector2.ZERO, 0.58, Color(0.025, 0.025, 0.05, 0.12))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
