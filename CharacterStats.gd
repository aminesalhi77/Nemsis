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

@export var mutant_id: String = ""
@export var character_name: String = "Character"
@export var family: String = "Pyroclast"
@export var max_health: int = 100
@export var current_health: int = 100
@export var attack: int = 20
@export var defense: int = 5
@export var speed: int = 50
@export var element: Element = Element.NEUTRAL

func _init(
	p_name: String = "Character",
	p_max_hp: int = 100,
	p_atk: int = 20,
	p_def: int = 5,
	p_speed: int = 50,
	p_element: Element = Element.NEUTRAL,
	p_id: String = "",
	p_family: String = ""
) -> void:
	mutant_id = p_id
	character_name = p_name
	family = p_family
	max_health = p_max_hp
	current_health = p_max_hp
	attack = p_atk
	defense = p_def
	speed = p_speed
	element = p_element

func take_damage(amount: int) -> int:
	current_health = max(0, current_health - amount)
	return current_health

func is_alive() -> bool:
	return current_health > 0
