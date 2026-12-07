extends CanvasLayer

@onready var building_manager = get_parent().get_node("BuildingManager")

var game_data: Dictionary = {}
var gold_label: Label

func _ready():
	# 1. Load JSON safely
	var file = FileAccess.open("res://Data/game_data.json", FileAccess.READ)
	if file:
		var json_string = file.get_as_text()
		file.close()
		
		var json = JSON.new()
		var error = json.parse(json_string)
		if error == OK:
			game_data = json.data
		else:
			push_error("JSON Parse Error: " + json.get_error_message())
	else:
		push_error("Could not find game_data.json!")

	# 2. Set up the Gold Label
	gold_label = Label.new()
	gold_label.name = "GoldLabel"
	gold_label.text = "Gold: %d" % GameManager.current_gold
	gold_label.position = Vector2(10, 10)
	add_child(gold_label)

	# 3. Connect to Economy Autoload
	GameManager.gold_changed.connect(_on_gold_changed)
	GameManager.purchase_failed.connect(_on_purchase_failed)

	# 4. Connect UI Buttons
	# Connect the Shop Button
	if has_node("HBoxContainer/ShopButton"):
		$HBoxContainer/ShopButton.pressed.connect(_on_shop_pressed)
	else:
		push_error("Could not find ShopButton in HBoxContainer!")
	
	# Connect the Fight Button
	if has_node("HBoxContainer/FightButton"):
		$HBoxContainer/FightButton.pressed.connect(_on_fight_pressed)
	else:
		push_error("Could not find FightButton in HBoxContainer!")

# --- UI SIGNAL FUNCTIONS ---

func _on_gold_changed(new_amount: int) -> void:
	if gold_label:
		gold_label.text = "Gold: %d" % new_amount

func _on_purchase_failed(reason: String) -> void:
	push_warning("Purchase failed: %s" % reason)

func _on_shop_pressed():
	# Look for the ShopUI node that is a sibling of this CanvasLayer
	var shop_ui = get_parent().get_node_or_null("ShopUI")
	if shop_ui:
		shop_ui.open_shop()
	else:
		print("Error: Could not find ShopUI node!")

func _on_fight_pressed():
	var main_node = get_node_or_null("/root/Main")
	if main_node:
		main_node.go_to_combat()
	else:
		push_error("Could not find /root/Main node to switch scenes!")
