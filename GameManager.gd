extends Node

# Emitted whenever the player's gold changes (initial value, tick income, spend).
signal gold_changed(new_amount: int)
# Emitted when spend_gold() is called but the player cannot afford the amount.
signal purchase_failed(reason: String)

@export_group("Economy")
@export var starting_gold: int = 1000
@export var tick_interval: float = 5.0

var current_gold: int = 1000
# List of Building instances currently placed on the map (their income is collected each tick).
var placed_buildings: Array = []

var _timer: Timer

func _ready() -> void:
	current_gold = starting_gold
	gold_changed.emit(current_gold)

	_timer = Timer.new()
	_timer.wait_time = tick_interval
	_timer.autostart = true
	_timer.one_shot = false
	_timer.timeout.connect(_on_tick)
	add_child(_timer)

# Called by Building._ready() so the building's income is collected each tick.
func register_building(building: Building) -> void:
	if building and building not in placed_buildings:
		placed_buildings.append(building)

# Called by Building._exit_tree() so removed/cancelled buildings stop generating income.
func unregister_building(building: Building) -> void:
	placed_buildings.erase(building)

func _on_tick() -> void:
	var total_income: int = 0
	for building in placed_buildings:
		if building and building.building_data.has("income"):
			total_income += int(building.building_data["income"])

	current_gold += total_income
	gold_changed.emit(current_gold)

# Attempt to deduct `amount` from the player's gold.
# Returns true on success, false (and emits purchase_failed) if the player is broke.
func spend_gold(amount: int) -> bool:
	if amount <= 0:
		return true
	if current_gold >= amount:
		current_gold -= amount
		gold_changed.emit(current_gold)
		return true
	else:
		purchase_failed.emit("Not enough gold to complete this purchase!")
		return false

func add_gold(amount: int) -> void:
	current_gold += amount
	gold_changed.emit(current_gold)
