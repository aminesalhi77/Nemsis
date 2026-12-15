extends SceneTree
## Pure rule smoke test. No game state, wallet, save files or purchases touched.
const Rules = preload("res://Scripts/World/DailyDealRules.gd")

func _initialize() -> void:
	var deal := {"type": "decoration", "scene": "CrystalFont", "gem_cost": 9, "purchased": false}
	var inventory := {"building:CrystalFont": 1, "gold_booster": 2, "other": 7}
	var before_deal: Dictionary = deal.duplicate(true)
	var before_inventory: Dictionary = inventory.duplicate(true)
	var good: Dictionary = Rules.propose(deal, 20, inventory)
	assert(good.ok and good.gems == 11 and good.item_id == "building:CrystalFont")
	assert(good.inventory["building:CrystalFont"] == 2 and good.inventory.gold_booster == 3 and good.inventory.other == 7)
	assert(good.deal.purchased and deal == before_deal and inventory == before_inventory)
	assert(not Rules.propose(deal, 8, inventory).ok)
	var invalid: Dictionary = deal.duplicate(true)
	invalid.scene = "Unknown"
	assert(not Rules.propose(invalid, 20, inventory).ok)
	invalid = deal.duplicate(true)
	invalid.purchased = true
	assert(not Rules.propose(invalid, 20, inventory).ok)
	invalid = deal.duplicate(true)
	invalid.gem_cost = -1
	assert(not Rules.propose(invalid, 20, inventory).ok)
	assert(not Rules.propose(deal, 20, {"gold_booster": 1000000000000}).ok)
	assert(not Rules.propose(deal, 20, {"building:CrystalFont": 1.5}).ok)
	print("Daily deal pure rule checks passed")
	quit(0)
