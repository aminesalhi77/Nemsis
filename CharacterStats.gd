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

const MAX_MANA: int = 100
const MANA_PER_BASIC_ATTACK: int = 25

@export var mutant_id: String = ""
@export var character_name: String = "Character"
@export var sheet_prefix: String = ""
@export var family: String = "Pyroclast"
@export var attack_type: String = "Melee" # "Melee" or "Ranged"
@export var tier: int = 1
@export var mutant_level: int = 1
@export var rarity: String = "Common" # Common, Rare, Epic, Legendary
@export var max_health: int = 100
@export var current_health: int = 100
@export var current_mana: int = 0
@export var attack: int = 20
@export var defense: int = 5
@export var speed: int = 50
@export var element: Element = Element.NEUTRAL
@export var genes: Array[String] = []
@export var character_trait: String = "Stoic"
@export var formation_slot: FormationSlot = FormationSlot.CENTER

var trait_name: String:
	get:
		return character_trait
	set(value):
		character_trait = value

var trait_applied: bool = false
var rarity_applied: bool = false
var is_boss: bool = false
# Only campaign encounters set a passive; normal arena bosses remain unchanged.
var campaign_boss_passive: String = ""
var campaign_boss_turns: int = 0
var campaign_boss_triggered: bool = false

# Task 7: Combat Status Effects (Turns Remaining)
var burn_turns: int = 0   # 5 dmg / turn
var freeze_turns: int = 0 # skip next turn
var poison_turns: int = 0 # 3 dmg / turn
# Provisional campaign-boss mechanics; ordinary arena starts at zero/false.
var shield_points: int = 0
var defense_buff_active: bool = false
var stun_turns: int = 0

static func get_rarity_stat_multiplier(r_name: String) -> float:
	match r_name.to_lower():
		"legendary":
			return 1.30
		"epic":
			return 1.18
		"rare":
			return 1.08
		_:
			return 1.00

static func get_rarity_aura_color(r_name: String) -> Color:
	match r_name.to_lower():
		"legendary":
			return Color("ffae2b")
		"epic":
			return Color("c654ff")
		"rare":
			return Color("38b6ff")
		_:
			return Color(1.0, 1.0, 1.0, 0.0) # Common has no special rarity glow

# Legacy API name retained for callers/saves; resolves a per-mutant presentation.
@warning_ignore("unused_parameter")
static func resolve_sheet_prefix(m_name: String = "", m_id: String = "", m_prefix: String = "", m_elem: int = Element.NEUTRAL) -> String:
	return MutantVisuals.resolve(m_id, m_prefix, m_name)

@warning_ignore("unused_parameter")
static func get_sheet_path_for_state(prefix: String, state_suffix: String = "Idle") -> String:
	return str(MutantVisuals.definition(prefix)["master"])

static func resolve_attack_type_for_family(fam_name: String) -> String:
	var low: String = fam_name.to_lower()
	if "tideborn" in low or "aetherian" in low or "umbra" in low or "prismatic" in low:
		return "Ranged"
	return "Melee"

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
	p_tier: int = 1,
	p_level: int = 1,
	p_rarity: String = "Common",
	p_attack_type: String = "",
	p_sheet_prefix: String = ""
) -> void:
	mutant_id = p_id
	character_name = p_name
	family = p_family
	attack_type = p_attack_type if not p_attack_type.is_empty() else resolve_attack_type_for_family(p_family)
	tier = p_tier
	mutant_level = clampi(p_level, 1, 50)
	rarity = p_rarity
	max_health = p_max_hp
	current_health = p_max_hp
	current_mana = 0
	attack = p_atk
	defense = p_def
	speed = p_speed
	element = p_element
	character_trait = p_trait
	sheet_prefix = resolve_sheet_prefix(p_name, p_id, p_sheet_prefix, p_element)

func apply_rarity_scaling_once() -> void:
	if rarity_applied:
		return
	var mult: float = get_rarity_stat_multiplier(rarity)
	if mult > 1.0:
		max_health = int(round(float(max_health) * mult))
		current_health = max_health
		attack = int(round(float(attack) * mult))
		defense = int(round(float(defense) * mult))
		speed = int(round(float(speed) * lerpf(1.0, mult, 0.5)))
	rarity_applied = true

func gain_mana(amount: int = MANA_PER_BASIC_ATTACK) -> void:
	current_mana = clampi(current_mana + amount, 0, MAX_MANA)

func can_use_special() -> bool:
	return is_alive() and current_mana >= MAX_MANA

func consume_all_mana() -> void:
	current_mana = 0

func get_formation_name() -> String:
	match formation_slot:
		FormationSlot.VANGUARD:
			return "Vanguard (-10% Dmg)"
		FormationSlot.FLANK:
			return "Flank (+10% Dmg)"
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

func clear_status_effects() -> void:
	burn_turns = 0
	freeze_turns = 0
	poison_turns = 0
	shield_points = 0
	defense_buff_active = false
	stun_turns = 0
