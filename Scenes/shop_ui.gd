extends CanvasLayer

# Removed "CenterContainer/" from all paths!
@onready var panel = $PanelContainer
@onready var building_manager = get_parent().get_node("BuildingManager")

func _ready():
	panel.hide()
	
	# ECONOMY TAB
	var economy = $PanelContainer/VBoxContainer/TabContainer/Economy
	economy.get_node("GoldMineButton").pressed.connect(func(): _spawn("GoldMine"))
	economy.get_node("MarketplaceButton").pressed.connect(func(): _spawn("Marketplace"))
	
	# MILITARY TAB
	var military = $PanelContainer/VBoxContainer/TabContainer/Military
	military.get_node("BarracksButton").pressed.connect(func(): _spawn("MilitaryBarracks"))
	military.get_node("DefenseTowerButton").pressed.connect(func(): _spawn("DefenseTower"))
	
	# CORE TAB
	var core = $PanelContainer/VBoxContainer/TabContainer/Core
	core.get_node("TownHallButton").pressed.connect(func(): _spawn("TownHall"))
	core.get_node("AviaryButton").pressed.connect(func(): _spawn("Aviary"))

func open_shop():
	panel.show()

func close_shop():
	panel.hide()

func _spawn(building_name: String):
	var path = "res://Scenes/Buildings/" + building_name + ".tscn"
	var scene = load(path)
	
	if scene:
		panel.hide() 
		building_manager.start_placement(scene)
	else:
		print("Error: Could not find ", path)
