extends RefCounted
## Copy-only validation for a decoration daily deal. No wallet or save writes.
const MAX_COUNT := 1000000000000
const ALLOWED := ["CrystalFont", "ImperialStatue"]

static func propose(deal: Dictionary, gems: int, inventory: Dictionary) -> Dictionary:
	if deal.get("type") != "decoration" or bool(deal.get("purchased", false)):
		return {"ok": false, "reason": "unavailable"}
	var scene: Variant = deal.get("scene")
	var raw_cost: Variant = deal.get("gem_cost")
	if not scene is String or scene not in ALLOWED or not _whole(raw_cost) or int(raw_cost) <= 0:
		return {"ok": false, "reason": "invalid_deal"}
	var cost: int = int(raw_cost)
	if gems < cost:
		return {"ok": false, "reason": "insufficient_gems"}
	var key: String = "building:" + scene
	var count: Variant = inventory.get(key, 0)
	var booster: Variant = inventory.get("gold_booster", 0)
	if not _whole(count) or not _whole(booster) or int(count) >= MAX_COUNT or int(booster) >= MAX_COUNT:
		return {"ok": false, "reason": "invalid_inventory"}
	var next_inventory: Dictionary = inventory.duplicate(true)
	next_inventory[key] = int(count) + 1
	next_inventory["gold_booster"] = int(booster) + 1
	var next_deal: Dictionary = deal.duplicate(true)
	next_deal["purchased"] = true
	return {"ok": true, "gems": gems - cost, "inventory": next_inventory, "deal": next_deal, "item_id": key}

static func _whole(value: Variant) -> bool:
	if not value is int and not value is float:
		return false
	var number: float = float(value)
	return is_finite(number) and number >= 0.0 and number <= MAX_COUNT and number == floor(number)
