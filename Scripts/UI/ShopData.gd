extends RefCounted
class_name ShopData
## Static content for the premium shop rebuilt in Scenes/shop_ui.gd.
##
## Everything the shop renders is declared here as plain data so a designer can
## add an item without touching layout code. Costs and caps are NOT duplicated:
## gold costs come from the live BUILDING_COSTS table in shop_ui.gd and the
## per-town-hall caps come from GameManager, so the shop can never drift from
## the sanctuary simulation.
##
## Sections intentionally with no entries yet (DECOR / ARMORY) render
## an in-frame "restocking" state rather than empty frames. Fill CONTENT below
## once the item art lands.

const SECTION_BUILDINGS := "buildings"
const SECTION_MUTANTS := "mutants"
const SECTION_DECOR := "decor"
const SECTION_ARMORY := "armory"
const SECTION_BOOSTERS := "boosters"

## Bottom dock, left to right. Icon art lives in Assets/UI/Theme/.
const SECTIONS: Array[Dictionary] = [
	{"id": SECTION_BUILDINGS, "label": "BUILDINGS", "icon": "Icon_Cat_Buildings.png"},
	{"id": SECTION_MUTANTS, "label": "MUTANTS", "icon": "Icon_Cat_Mutants.png"},
	{"id": SECTION_DECOR, "label": "DECOR", "icon": "Icon_Cat_Decor.png"},
	{"id": SECTION_ARMORY, "label": "ARMORY", "icon": "Icon_Cat_Armory.png"},
	{"id": SECTION_BOOSTERS, "label": "BOOSTERS", "icon": "Icon_Cat_Boosters.png"},
]

const SECTION_BLURBS: Dictionary = {
	SECTION_BUILDINGS: "Place buildings on the map; gold is charged when placed",
	SECTION_MUTANTS: "Buy larvae for your inventory · preview idle and flex",
	SECTION_DECOR: "Place connected paths and decorate your sanctuary",
	SECTION_ARMORY: "Blades, armour and war banners for your warriors",
	SECTION_BOOSTERS: "Consumables are stored in inventory for later use",
}

## Which GameManager "scene" each building card buys. Order is the card order.
## "art" is the icon in Assets/Buildings/; "size" is the footprint shown on the
## card. Costs are looked up live from BUILDING_COSTS.
const BUILDING_CARDS: Array[Dictionary] = [
	{
		"scene": "TownHall", "name": "Town Hall", "art": "TownHallColonial/TownHall_Level_01.png",
		"size": "2x2 to 4x4", "blurb": "Free sanctuary headquarters",
	},
	{
		"scene": "GoldMine", "name": "Gold Mine", "art": "GoldMineSpace/GoldMine_Level_01.png",
		"size": "2x2 to 4x4", "blurb": "Steady gold income",
	},
	{"scene": "GoldVault", "name": "Gold Vault", "art": "GoldVaultSpace/GoldVault_Level_01_Full.png", "size": "2x2 to 4x4", "blurb": "Increase shared gold capacity"},
	{"scene": "LarvaMachine", "name": "Larva Machine", "art": "LarvaMachine/Level_01.png", "size": "2x2 to 3x3", "blurb": "Hatch larvae in glass chambers"},
	{"scene": "Breeder", "name": "Breeding Station", "art": "Breeder/Breeder_Level_01.png", "size": "3x3", "blurb": "Breed two ready mutants · upgrade for better odds"},
	{"scene": "PyroHabitat", "name": "Pyro Habitat", "art": "Habitats/Pyro_Level_01.png", "size": "3x3 to 5x5", "blurb": "Homes for Pyro mutants"},
	{"scene": "TerraHabitat", "name": "Terra Habitat", "art": "Habitats/Terra_Level_01.png", "size": "3x3 to 5x5", "blurb": "Homes for Terra mutants"},
	{"scene": "AquaHabitat", "name": "Aqua Habitat", "art": "Habitats/Aqua_Level_01.png", "size": "3x3 to 5x5", "blurb": "Homes for Aqua mutants"},
	{"scene": "MechaHabitat", "name": "Mecha Habitat", "art": "Habitats/Mecha_Level_01.png", "size": "3x3 to 5x5", "blurb": "Homes for Mecha mutants"},
	{"scene": "AetherHabitat", "name": "Aether Habitat", "art": "Habitats/Aether_Level_01.png", "size": "3x3 to 5x5", "blurb": "Homes for Aether mutants"},
	{"scene": "UmbraHabitat", "name": "Umbra Habitat", "art": "Habitats/Umbra_Level_01.png", "size": "3x3 to 5x5", "blurb": "Homes for Umbra mutants"},
	{"scene": "PrismHabitat", "name": "Prism Habitat", "art": "Habitats/Prism_Level_01.png", "size": "3x3 to 5x5", "blurb": "Homes for Prism mutants"},
]

## Mutant cards. Only rigged identities are listed — the shop promises an
## animated preview, so a mutant without a rig would be a broken card. Add the
## remaining identities here as their rigs land.
const MUTANT_CARDS: Array[Dictionary] = [
	{
		"id": "mutant_011", "name": "Cheester", "family": "Mechatron",
		"rarity": "Rare", "visual_rarity": "Rare", "accent": Color("ffba46"),
		"larva": "Larva_Cheester.png",
	},
	{
		"id": "mutant_063", "name": "Crystalline Sovereign", "family": "Prismatic",
		"rarity": "Legendary", "visual_rarity": "Legendary", "accent": Color("c478ff"),
		"larva": "Larva_Sovereign.png",
	},
	{
		"id": "mutant_072", "name": "Wolfskin Warden", "family": "Beastkin",
		"rarity": "Epic", "visual_rarity": "Epic", "accent": Color("d95570"),
		"larva": "Larva_WolfskinWarden.png",
	},
	{
		"id": "mutant_101", "name": "Pyro", "family": "Elemental",
		"rarity": "Common", "visual_rarity": "Common", "accent": Color("f7793c"),
		"larva": "Larva_Pyro.png",
	},
	{
		"id": "mutant_102", "name": "Aqua", "family": "Elemental",
		"rarity": "Common", "visual_rarity": "Common", "accent": Color("54cdea"),
		"larva": "Larva_Aqua.png",
	},
	{
		"id": "mutant_103", "name": "Terra", "family": "Elemental",
		"rarity": "Common", "visual_rarity": "Common", "accent": Color("bd9865"),
		"larva": "Larva_Terra.png",
	},
	{
		"id": "mutant_104", "name": "Aether", "family": "Elemental",
		"rarity": "Common", "visual_rarity": "Common", "accent": Color("e4d79f"),
		"larva": "Larva_Aether.png",
	},
	{
		"id": "mutant_105", "name": "Umbra", "family": "Voidspawn",
		"rarity": "Common", "visual_rarity": "Common", "accent": Color("a87bd7"),
		"larva": "Larva_Umbra.png",
	},
	{
		"id": "mutant_106", "name": "Mecha", "family": "Mechatron",
		"rarity": "Common", "visual_rarity": "Common", "accent": Color("63cbd9"),
		"larva": "Larva_Mecha.png",
	},
	{
		"id": "mutant_107", "name": "Prism", "family": "Prismatic",
		"rarity": "Common", "visual_rarity": "Common", "accent": Color("cfb1ea"),
		"larva": "Larva_Prism.png",
	},
	{
		"id": "mutant_109", "name": "Abyssal Diver", "family": "Biomech",
		"rarity": "Epic", "visual_rarity": "Epic", "accent": Color("53acba"),
		"larva": "Larva_AbyssalDiver.png",
	},
	{
		"id": "mutant_110", "name": "Skeleton King", "family": "Voidspawn",
		"rarity": "Epic", "visual_rarity": "Epic", "accent": Color("a181bd"),
		"larva": "Larva_SkeletonKing.png",
	},
	{
		"id": "mutant_108", "name": "Gravebound", "family": "Voidspawn",
		"rarity": "Rare", "visual_rarity": "Rare", "accent": Color("9da477"),
		"larva": "Larva_Gravebound.png",
	},
	{
		"id": "mutant_111", "name": "Dread Cavalier", "family": "Voidspawn",
		"rarity": "Legendary", "visual_rarity": "Legendary", "accent": Color("d3755c"),
		"larva": "Larva_DreadCavalier.png",
	},
	{
		"id": "mutant_112", "name": "Ember Serpent", "family": "Elemental",
		"rarity": "Legendary", "visual_rarity": "Legendary", "accent": Color("db7540"),
		"larva": "Larva_EmberSerpent.png",
	},
	{
		"id": "mutant_113", "name": "Crow Reactor", "family": "Biomech",
		"rarity": "Epic", "visual_rarity": "Epic", "accent": Color("a7d251"),
		"larva": "Larva_CrowReactor.png",
	},
	{
		"id": "mutant_114", "name": "Rift Bellower", "family": "Elemental",
		"rarity": "Rare", "visual_rarity": "Rare", "accent": Color("80e6d9"),
		"larva": "Larva_RiftBellower.png",
	},
]

## Per-rarity larva pricing, in premium gems. Keyed by rarity, so the generic
## "Mutant Larva" strip can price a hatch without a bespoke entry.
const LARVA_PRICES: Dictionary = {
	"Common": 20, # Provisional until economy tuning.
	"Rare": 40,
	"Epic": 95,
	"Legendary": 180,
}

const LARVA_HATCH_HOURS: Dictionary = {
	"Common": 1, # Provisional; balance may change.
	"Rare": 4,
	"Epic": 10,
	"Legendary": 22,
}

## Booster stock. "item" is a GameManager inventory id so buying routes through
## the existing add_inventory_item() rather than inventing an economy.
const BOOSTER_CARDS: Array[Dictionary] = [
	# Provisional economy values; not final pricing.
	{"item": "breed_dna_01", "name": "Breed DNA 1%", "blurb": "Adds 1% Breed DNA", "gems": 2},
	{"item": "breed_dna_10", "name": "Breed DNA 10%", "blurb": "Adds 10% Breed DNA", "gems": 10},
	{"item": "breed_dna_50", "name": "Breed DNA 50%", "blurb": "Adds 50% Breed DNA", "gems": 40},
	{"item": "breed_dna_100", "name": "Breed DNA 100%", "blurb": "Adds 100% Breed DNA", "gems": 75},
	{
		"item": "gold_booster", "name": "Royal Gold Booster",
		"blurb": "Use later for +750 gold", "gems": 12,
	},
	{
		"item": "gem_pouch", "name": "Arcane Gem Pouch",
		"blurb": "Use later for +8 premium gems", "gems": 18,
	},
	{
		"item": "xp_tome", "name": "Mutant Resonance Tome",
		"blurb": "Use later to level a mutant", "gems": 45,
	},
]

const ART_THEME_DIR := "res://Assets/UI/Theme/"
const ART_BUILDINGS_DIR := "res://Assets/Buildings/"

## Which sections have authored item art. Sections not listed here show the
## "restocking" placeholder so the screen never looks broken.
const POPULATED_SECTIONS: Array[String] = [
	SECTION_BUILDINGS, SECTION_MUTANTS, SECTION_DECOR, SECTION_BOOSTERS,
]


static func section_label(section_id: String) -> String:
	for section in SECTIONS:
		if str(section["id"]) == section_id:
			return str(section["label"])
	return section_id.to_upper()


static func section_blurb(section_id: String) -> String:
	return str(SECTION_BLURBS.get(section_id, ""))


static func is_populated(section_id: String) -> bool:
	return POPULATED_SECTIONS.has(section_id)


static func theme_art(file_name: String) -> String:
	return ART_THEME_DIR + file_name


static func building_art(file_name: String) -> String:
	return ART_BUILDINGS_DIR + file_name


static func larva_price(rarity: String) -> int:
	return int(LARVA_PRICES.get(rarity, 40))


static func hatch_hours(rarity: String) -> int:
	return int(LARVA_HATCH_HOURS.get(rarity, 4))
