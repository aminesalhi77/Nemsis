@tool
extends EditorScript

func _run() -> void:
	print("🚀 Starting Building Generator...")
	
	# Check if paths exist
	var script_path = "res://Scripts/Managers/Building.gd"
	var assets_path = "res://Assets/Buildings/"
	
	if not FileAccess.file_exists(script_path):
		print("❌ ERROR: Could not find Building.gd at: ", script_path)
		return
		
	var buildings_data = [
		{"name": "GoldMine", "file": "gold mine.png", "grid": Vector2i(2, 2)},
		{"name": "Marketplace", "file": "marketplace.png", "grid": Vector2i(2, 2)},
		{"name": "LavaDragonLair", "file": "Lava Dragon Lair.png", "grid": Vector2i(3, 3)},
		{"name": "CoralReefTemple", "file": "Coral Reef Temple Lagoon.png", "grid": Vector2i(3, 3)},
		{"name": "LushForest", "file": "lush forest.png", "grid": Vector2i(3, 3)},
		{"name": "Aviary", "file": "aviary.png", "grid": Vector2i(3, 3)},
		{"name": "ManaWell", "file": "mana well.png", "grid": Vector2i(2, 2)},
		{"name": "MilitaryBarracks", "file": "military barrack.png", "grid": Vector2i(2, 2)},
		{"name": "Blacksmith", "file": "blacksmith.png", "grid": Vector2i(2, 2)},
		{"name": "DefenseTower", "file": "defense tower.png", "grid": Vector2i(1, 1)},
		{"name": "TownHall", "file": "Town Hall.png", "grid": Vector2i(4, 4)}
	]

	for data in buildings_data:
		var tex_path = assets_path + data.file
		print("Attempting to load: ", tex_path)
		
		if not FileAccess.file_exists(tex_path):
			print("❌ ERROR: Image not found! -> ", tex_path)
			continue # Skip to the next building if this image is missing

		# 1. Create Root Node
		var root = Node2D.new()
		root.name = data.name
		
		# 2. Attach Building.gd
		var script = load(script_path)
		if script:
			root.set_script(script)
			root.building_name = data.name
			root.grid_size = data.grid
		
		# 3. Create Sprite2D
		var sprite = Sprite2D.new()
		sprite.name = "Sprite2D"
		
		# 4. Load Image
		var tex = load(tex_path)
		sprite.texture = tex
		
		# Auto-scale it down to fit the grid
		sprite.scale = Vector2(0.2, 0.2) 
		# Auto-offset the Y in local texture space so the bottom of the image sits on the origin (0,0)
		sprite.offset.y = -tex.get_height() * 0.5
			
		root.add_child(sprite)
		sprite.owner = root
		
		# 5. Pack and Save the Scene
		var packed = PackedScene.new()
		packed.pack(root)
		
		var save_path = "res://Scenes/Buildings/" + data.name + ".tscn"
		ResourceSaver.save(packed, save_path)
		print("✅ Created: ", save_path)
		
	print("🎉 Finished!")
