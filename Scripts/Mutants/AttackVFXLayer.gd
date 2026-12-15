extends Node2D
class_name AttackVFXLayer
## Two pooled CanvasItem batches per attack: alpha smoke/materials and restrained
## additive light. No bloom/world-environment setting is required on mobile.
const TEXTURES: Dictionary = {
	"ranged_fire": preload("res://Assets/VFX/Attacks/RangedFire.png"),
	"ranged_ice": preload("res://Assets/VFX/Attacks/RangedIce.png"),
	"ranged_lightning": preload("res://Assets/VFX/Attacks/RangedLightning.png"),
	"ranged_earth": preload("res://Assets/VFX/Attacks/RangedEarth.png"),
	"ranged_staff": preload("res://Assets/VFX/Attacks/RangedStaff.png"),
	"master_slash": preload("res://Assets/VFX/VFX_Slash.png"),
	"master_impact": preload("res://Assets/VFX/VFX_Impact.png"),
	"glow": preload("res://Assets/VFX/Attacks/SoftGlow.png"),
	"spark": preload("res://Assets/VFX/Attacks/Spark.png"),
	"flare": preload("res://Assets/VFX/Attacks/StarFlare.png"),
	"smoke": preload("res://Assets/VFX/Attacks/SmokeWisp.png")
}
var commands: Array[Dictionary] = []

func configure(additive: bool) -> void:
	if additive:
		var blend := CanvasItemMaterial.new()
		blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = blend
	z_index = 1 if additive else 0

func set_commands(packet: Array[Dictionary], blend: String) -> void:
	# Empty replacement packets are common; no previous drawing needs clearing.
	# Do not enqueue two redundant redraws per tick for an already-empty layer.
	if commands.is_empty() and packet.is_empty():
		return
	commands.clear()
	for command in packet:
		if str(command.get("blend", "mix")) == blend:
			commands.append(command)
	queue_redraw()

func _draw() -> void:
	for command in commands:
		match str(command["kind"]):
			"poly":
				# Variable frame times can hit a final subpixel/zero-area facet
				# between authored samples. Cull it before CanvasItem triangulates.
				if not Geometry2D.triangulate_polygon(command["points"]).is_empty():
					draw_polygon(command["points"], command["colors"])
			"line":
				draw_polyline_colors(command["points"], command["colors"], float(command["width"]), true)
			"sprite":
				var size: Vector2 = command["size"]
				draw_set_transform(command["position"], float(command["angle"]))
				draw_texture_rect(TEXTURES[command["texture"]], Rect2(-size * 0.5, size), false, command["color"])
				draw_set_transform(Vector2.ZERO)
