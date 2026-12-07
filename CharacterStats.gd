extends Resource
class_name CharacterStats

enum Element {
	NEUTRAL,
	FIRE,
	WATER,
	EARTH,
	AETHER,
	UMBRA,
	MECHA,
	PRISM
}

enum FormationSlot {
	VANGUARD, # Front: -10% damage taken
	CENTER,   # Middle: balanced
	FLANK     # Back: +10% damage dealt
}

@export var mutant_id: String = ""
@export var character_name: String = "Character"
@export var family: String = "Pyroclast"
@export var tier: int = 1
@export var max_health: int = 100
@export var current_health: int = 100
@export var attack: int = 20
@export var defense: int = 5
@export var speed: int = 50
@export var element: Element = Element.NEUTRAL
@export var character_trait: String = "Stoic"
@export var formation_slot: FormationSlot = FormationSlot.CENTER

# Alias property if callers read/write `stats.trait_name`
var trait_name: String:
	get:
		return character_trait
	set(value):
		character_trait = value

var trait_applied: bool = false

func _init(
	p_name: String = "Character",
	p_max_hp: int = 100,
	p_atk: int = 20,
	p_def: int = 5,
	p_speed: int = 50,
	p_element: Element = Element.NEUTRAL,
	p_id: String = "",
	p_family: String = "",
	p_trait: String = "Stoic",
	p_tier: int = 1
) -> void:
	mutant_id = p_id
	character_name = p_name
	family = p_family
	tier = p_tier
	max_health = p_max_hp
	current_health = p_max_hp
	attack = p_atk
	defense = p_def
	speed = p_speed
	element = p_element
	character_trait = p_trait

func get_formation_name() -> String:
	match formation_slot:
		FormationSlot.VANGUARD:
			return "Vanguard (-10% Dmg Taken)"
		FormationSlot.FLANK:
			return "Flank (+10% Dmg Dealt)"
		_:
			return "Center"

func get_formation_short_tag() -> String:
	match formation_slot:
		FormationSlot.VANGUARD:
			return "Vanguard"
		FormationSlot.FLANK:
			return "Flank"
		_:
			return "Center"

func take_damage(amount: int) -> int:
	current_health = maxi(0, current_health - amount)
	return current_health

func is_alive() -> bool:
	return current_health > 0
