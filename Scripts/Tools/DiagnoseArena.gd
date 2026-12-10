extends Node
## Diagnostic: reports arena state at runtime. Attach as child of CombatScene.
func _ready() -> void:
	print("=== DIAGNOSE ARENA ===")
	var scene_path: String = get_tree().current_scene.scene_file_path if get_tree().current_scene else "none"
	print("Loaded combat scene path: ", scene_path)

	var root := get_parent() if get_parent() else self
	print("Root node: ", root.name)
	print("Children under root:")
	for c in root.get_children():
		print("  - ", c.name, " (type=", c.get_class(), ")")

	var ref_sprite := root.get_node_or_null("RefereeSprite")
	if ref_sprite:
		print("WARNING: RefereeSprite STILL EXISTS: ", ref_sprite)
	else:
		print("OK: RefereeSprite NOT FOUND (old referee removed)")

	var bg := root.get_node_or_null("AnimatedBackground")
	if bg and bg is TextureRect:
		var tex_path: String = bg.texture.resource_path if bg.texture else "null"
		if "ArenaHall" in tex_path:
			print("OK: AnimatedBackground -> ArenaHall.png")
		elif "Stadium_Frame" in tex_path:
			print("ERROR: AnimatedBackground -> OLD Stadium_Frame_1.png")
		else:
			print("UNKNOWN: AnimatedBackground -> ", tex_path)
	else:
		print("WARNING: AnimatedBackground node missing")

	var skel := root.get_node_or_null("RefereeSkeleton")
	if skel:
		print("OK: RefereeSkeleton present at ", skel.position, " scale=", skel.scale)
	else:
		print("WARNING: RefereeSkeleton MISSING")
