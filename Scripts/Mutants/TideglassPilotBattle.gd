extends Node
## Developer-only actual CombatScene replay. It injects a temporary catalog
## record in memory and uses replay mode; it does not grant a collectible.
const BATTLE: PackedScene = preload("res://Scenes/combat_scene.tscn")
const PILOT := {
	"id": "mutant_115", "name": "Tideglass Ranger", "family": "Tideborn",
	"sheet_prefix": "TideglassRanger", "attack_type": "Melee", "tier": 2,
	"rarity": "Common", "level": 1, "hp": 260, "attack": 43,
	"defense": 15, "speed": 48, "element": "Aqua", "trait": "Vigilant",
	"genes": ["Aqua"],
	"gene_attacks": [{"id": "tidehook_thrust", "gene": "Aqua", "name": "Tidehook Thrust", "delivery": "melee", "animation": "attack_aqua", "status": "animated"}]
}
var _old_entry: Dictionary = {}
var _had_entry := false

func _ready() -> void:
	# Ensure the regular catalog is loaded before temporarily extending it.
	var other := GeneCombatRoster.catalog_entry("mutant_011")
	if other.is_empty():
		push_error("Pilot battle: Cheester catalog entry missing")
		return
	_had_entry = GeneCombatRoster._catalog.has("mutant_115")
	if _had_entry:
		_old_entry = (GeneCombatRoster._catalog["mutant_115"] as Dictionary).duplicate(true)
	GeneCombatRoster._catalog["mutant_115"] = PILOT.duplicate(true)
	var ally := GeneCombatRoster.catalog_entry("mutant_103")
	var enemy := GeneCombatRoster.catalog_entry("mutant_102")
	if ally.is_empty() or enemy.is_empty():
		push_error("Pilot battle: test opponents missing")
		return
	var scene := BATTLE.instantiate()
	var replay := {"seed": 115, "player_dicts": [PILOT.duplicate(true), other, ally], "enemy_dicts": [enemy, other.duplicate(true), ally.duplicate(true)]}
	scene.call("configure_3v3_arena", [other, ally, enemy], {}, replay)
	add_child(scene)

func _exit_tree() -> void:
	if _had_entry:
		GeneCombatRoster._catalog["mutant_115"] = _old_entry
	else:
		GeneCombatRoster._catalog.erase("mutant_115")
