#!/usr/bin/env python3
"""
Generates 100 unique Tier 1 mutant characters across all 7 Nemsis families with:
- Rarity (Common, Rare, Epic, Legendary)
- Combat Traits (Stoic, Frenzied, Swift, Juggernaut, Ruthless, Vigilant)
- Strict 7-Element RPS matrix (Pyro > Sylvan/Terra > Tideborn/Aqua > Pyro, and Aether > Umbra > Prism > Mecha > Aether, plus cross-wheel counters)
- Tier 2 DNA Splicing hybrid recipes & Arena League tables.
"""
import json
import os
import random
import re

TRAITS = {
    "Stoic": {"def": 5, "desc": "+5 DEF"},
    "Frenzied": {"atk": 5, "spd": -2, "desc": "+5 ATK, -2 SPD"},
    "Swift": {"spd": 10, "desc": "+10 SPD"},
    "Juggernaut": {"hp": 45, "spd": -3, "desc": "+45 HP, -3 SPD"},
    "Ruthless": {"atk": 7, "def": -2, "desc": "+7 ATK, -2 DEF"},
    "Vigilant": {"def": 3, "spd": 5, "desc": "+3 DEF, +5 SPD"},
}

RARITIES = {
    "Common": {"stat_mult": 1.00, "aura_color": "#B0BEC5"},
    "Rare": {"stat_mult": 1.15, "aura_color": "#29B6F6"},
    "Epic": {"stat_mult": 1.32, "aura_color": "#AB47BC"},
    "Legendary": {"stat_mult": 1.55, "aura_color": "#FFD54F"},
}

ARENA_LEAGUES = [
    {"id": "bronze", "name": "Bronze League", "min_wins": 0, "gold_reward": 500, "gem_reward": 2, "enemy_level_range": [1, 3]},
    {"id": "silver", "name": "Silver League", "min_wins": 5, "gold_reward": 850, "gem_reward": 5, "enemy_level_range": [4, 8]},
    {"id": "gold", "name": "Gold League", "min_wins": 12, "gold_reward": 1400, "gem_reward": 10, "enemy_level_range": [9, 15]},
    {"id": "legendary", "name": "Legendary League", "min_wins": 25, "gold_reward": 2500, "gem_reward": 20, "enemy_level_range": [16, 25]},
]

FAMILIES = [
    {
        "family": "Pyroclast",
        "element": "Pyro",
        "hp_range": (240, 480),
        "atk_range": (38, 80),
        "def_range": (14, 36),
        "spd_range": (12, 52),
        "prefixes": [
            "Infernal", "Volcanic", "Obsidian", "Molten", "Cinder",
            "Pyroclastic", "Hellfire", "Magma", "Ashen", "Brimstone",
            "Scorched", "Emberheart", "Caldera", "Sulfuric", "Ignited"
        ],
        "nouns": [
            "Colossus", "Juggernaut", "Behemoth", "Crusher", "Titan",
            "Ravager", "Vanguard", "Berserker", "Golem", "Mauler",
            "Warlord", "Destroyer", "Dreadnought", "Brute", "Overlord"
        ],
    },
    {
        "family": "Tideborn",
        "element": "Aqua",
        "hp_range": (160, 360),
        "atk_range": (26, 68),
        "def_range": (8, 28),
        "spd_range": (48, 92),
        "prefixes": [
            "Abyssal", "Coral", "Tidal", "Riptide", "Bioluminescent",
            "Maelstrom", "Deepsea", "Glacial", "Tempest", "Nautical",
            "Pelagic", "Brineborn", "Siren's", "Leviathan", "Frostwave"
        ],
        "nouns": [
            "Siren", "Trident", "Corsair", "Lancer", "Oracle",
            "Hydromancer", "Stalker", "Leviathan", "Myrmidon", "Sentinel",
            "Reaver", "Tidecaller", "Serpent", "Valkyrie", "Harpooner"
        ],
    },
    {
        "family": "Sylvan",
        "element": "Terra",
        "hp_range": (280, 500),
        "atk_range": (20, 62),
        "def_range": (18, 40),
        "spd_range": (10, 48),
        "prefixes": [
            "Ancient", "Verdant", "Thornbark", "Mossbound", "Elderwood",
            "Rootwoven", "Briarheart", "Heartwood", "Primeval", "Canopy",
            "Sporebloom", "Wildgrowth", "Ironoak", "Grove", "Evergreen"
        ],
        "nouns": [
            "Treant", "Guardian", "Warden", "Ancientspawn", "Goliath",
            "Behemoth", "Druid", "Keeper", "Protector", "Watcher",
            "Sentinel", "Elder", "Colossus", "Shepherd", "Dryad"
        ],
    },
    {
        "family": "Aetherian",
        "element": "Aether",
        "hp_range": (140, 340),
        "atk_range": (30, 76),
        "def_range": (6, 26),
        "spd_range": (58, 100),
        "prefixes": [
            "Celestial", "Radiant", "Seraphic", "Solar", "Astral",
            "Luminous", "Dawnbringer", "Halcyon", "Empyrean", "Starlit",
            "Sunforged", "Divinity", "Zephyr", "Aureate", "Skyborne"
        ],
        "nouns": [
            "Archon", "Seraph", "Valkyrie", "Herald", "Arbiter",
            "Paladin", "Templar", "Ascendant", "Paragon", "Evangel",
            "Justiciar", "Wingblade", "Luminary", "Skyweaver", "Phoenix"
        ],
    },
    {
        "family": "Umbral",
        "element": "Umbra",
        "hp_range": (100, 290),
        "atk_range": (42, 80),
        "def_range": (0, 20),
        "spd_range": (62, 100),
        "prefixes": [
            "Voidstalker", "Nightfall", "Phantom", "Duskblade", "Nether",
            "Shadowveil", "Eclipsed", "Grim", "Abysswalker", "Venomous",
            "Riftborn", "Spectral", "Hollow", "Blighted", "Twilight"
        ],
        "nouns": [
            "Assassin", "Reaper", "Wraith", "Nightblade", "Shade",
            "Executioner", "Whisper", "Cutthroat", "Saboteur", "Specter",
            "Slayer", "Prowler", "Banshee", "Viper", "Harbinger"
        ],
    },
    {
        "family": "Mechatron",
        "element": "Mecha",
        "hp_range": (220, 470),
        "atk_range": (28, 74),
        "def_range": (20, 40),
        "spd_range": (18, 65),
        "prefixes": [
            "Clockwork", "Steamforged", "Brassclad", "Irongear", "Aethertech",
            "Chrono", "Piston", "Voltaic", "Copperplate", "Boiler",
            "Arcweld", "Overclocked", "Steelclad", "Turbine", "Titanium"
        ],
        "nouns": [
            "Automaton", "Centurion", "Dreadnought", "Goliath", "Enforcer",
            "Warmachine", "Construct", "Strider", "Bastion", "Mech",
            "Artillery", "Vanguard", "Colossus", "Sentinel", "Titan"
        ],
    },
    {
        "family": "Prismatic",
        "element": "Prism",
        "hp_range": (130, 380),
        "atk_range": (32, 78),
        "def_range": (12, 38),
        "spd_range": (38, 94),
        "prefixes": [
            "Crystalline", "Refractive", "Amethyst", "Sapphire", "Rubyshard",
            "Diamond", "Opaline", "Quartzborn", "Shatterlight", "Iridescent",
            "Gemcore", "Faceted", "Spectrum", "Starshard", "Tourmaline"
        ],
        "nouns": [
            "Sovereign", "Shardweaver", "Prismancer", "Monolith", "Chimera",
            "Gorgon", "Avatar", "Arcanist", "Drake", "Obelisk",
            "Lancer", "Mirage", "Aegis", "Spire", "Wyrm"
        ],
    },
]

HYBRID_RECIPES = {
    "Pyro+Pyro": {"name": "Magmacore Overlord", "family": "Pyroclast", "element": "Pyro", "bonus_mult": 1.35},
    "Aqua+Aqua": {"name": "Maelstrom Empress", "family": "Tideborn", "element": "Aqua", "bonus_mult": 1.35},
    "Terra+Terra": {"name": "Worldtree Behemoth", "family": "Sylvan", "element": "Terra", "bonus_mult": 1.35},
    "Aether+Aether": {"name": "Solaris Seraphim", "family": "Aetherian", "element": "Aether", "bonus_mult": 1.35},
    "Umbra+Umbra": {"name": "Oblivion Nightlord", "family": "Umbral", "element": "Umbra", "bonus_mult": 1.35},
    "Mecha+Mecha": {"name": "Omega Dreadnought", "family": "Mechatron", "element": "Mecha", "bonus_mult": 1.35},
    "Prism+Prism": {"name": "Astral Diamond Wyrm", "family": "Prismatic", "element": "Prism", "bonus_mult": 1.35},

    "Aqua+Pyro": {"name": "Steamveil Leviathan", "family": "Tideborn-Pyroclast", "element": "Pyro", "bonus_mult": 1.40},
    "Pyro+Terra": {"name": "Ashroot Treant", "family": "Pyroclast-Sylvan", "element": "Pyro", "bonus_mult": 1.40},
    "Aether+Pyro": {"name": "Sunflare Archon", "family": "Aetherian-Pyroclast", "element": "Aether", "bonus_mult": 1.40},
    "Pyro+Umbra": {"name": "Hellshade Reaper", "family": "Pyroclast-Umbral", "element": "Umbra", "bonus_mult": 1.40},
    "Mecha+Pyro": {"name": "Furnace Goliath", "family": "Mechatron-Pyroclast", "element": "Mecha", "bonus_mult": 1.40},
    "Prism+Pyro": {"name": "Rubyfire Chimera", "family": "Prismatic-Pyroclast", "element": "Prism", "bonus_mult": 1.40},

    "Aqua+Terra": {"name": "Mirebloom Hydra", "family": "Tideborn-Sylvan", "element": "Terra", "bonus_mult": 1.40},
    "Aether+Aqua": {"name": "Tempest Valkyrie", "family": "Aetherian-Tideborn", "element": "Aqua", "bonus_mult": 1.40},
    "Aqua+Umbra": {"name": "Abyssal Phantom", "family": "Tideborn-Umbral", "element": "Umbra", "bonus_mult": 1.40},
    "Aqua+Mecha": {"name": "Nautilus Submersible", "family": "Mechatron-Tideborn", "element": "Mecha", "bonus_mult": 1.40},
    "Aqua+Prism": {"name": "Sapphire Tideweaver", "family": "Prismatic-Tideborn", "element": "Prism", "bonus_mult": 1.40},

    "Aether+Terra": {"name": "Edenwing Guardian", "family": "Aetherian-Sylvan", "element": "Aether", "bonus_mult": 1.40},
    "Terra+Umbra": {"name": "Blightwood Stalker", "family": "Sylvan-Umbral", "element": "Terra", "bonus_mult": 1.40},
    "Mecha+Terra": {"name": "Ironbark Colossus", "family": "Mechatron-Sylvan", "element": "Terra", "bonus_mult": 1.40},
    "Prism+Terra": {"name": "Emerald Geode Titan", "family": "Prismatic-Sylvan", "element": "Prism", "bonus_mult": 1.40},

    "Aether+Umbra": {"name": "Twilight Nephilim", "family": "Aetherian-Umbral", "element": "Aether", "bonus_mult": 1.42},
    "Aether+Mecha": {"name": "Cybernetic Seraph", "family": "Aetherian-Mechatron", "element": "Mecha", "bonus_mult": 1.40},
    "Aether+Prism": {"name": "Starlight Prismancer", "family": "Aetherian-Prismatic", "element": "Aether", "bonus_mult": 1.40},

    "Mecha+Umbra": {"name": "Stealthblade Cyborg", "family": "Mechatron-Umbral", "element": "Umbra", "bonus_mult": 1.40},
    "Prism+Umbra": {"name": "Amethyst Voidwyrm", "family": "Prismatic-Umbral", "element": "Umbra", "bonus_mult": 1.40},

    "Mecha+Prism": {"name": "Lasercore Automaton", "family": "Mechatron-Prismatic", "element": "Mecha", "bonus_mult": 1.40},
}


def title_clean(word: str) -> str:
    return word[0].upper() + word[1:]


def pick_weighted_rarity(rng: random.Random) -> str:
    roll = rng.random()
    if roll < 0.50:
        return "Common"
    if roll < 0.80:
        return "Rare"
    if roll < 0.94:
        return "Epic"
    return "Legendary"


def build_lore_entry(name: str, family: str, element: str, trait: str, rarity: str) -> str:
    family_origins = {
        "Pyroclast": "forged beneath the boiling magma vents of the Volcanic Rift",
        "Tideborn": "awakened in the crushing bioluminescent trenches of the Abyssal Reef",
        "Sylvan": "bound to the ancient root-shrines of the Primeval Canopy",
        "Aetherian": "born amid the storm-crowned spires of the Sky Citadel",
        "Umbral": "summoned from the starless void fractures beyond the Eclipse Gate",
        "Mechatron": "assembled inside the high-voltage foundries of the Cyber Foundry",
        "Prismatic": "crystallized within the refracting ley-chambers of the Prism Spire",
    }
    trait_notes = {
        "Stoic": "Unshakeable under fire, it anchors the frontline like living bastion stone.",
        "Frenzied": "Driven by volatile battle-rage, every strike surges with reckless power.",
        "Swift": "Moving faster than stadium floodlights can track, it strikes before foes react.",
        "Juggernaut": "Its towering mass shrugs off blows that would shatter lesser gladiators.",
        "Ruthless": "Engineered for relentless offense, it presses every opening without mercy.",
        "Vigilant": "Hyper-attuned to arena currents, it counters threats with razor precision.",
    }
    origin = family_origins.get(family, "awakened within the Floating Sanctuary labs")
    t_note = trait_notes.get(trait, "Feared across every league of the Nemsis Colosseum.")
    return (
        f"A {rarity} {family} gladiator {origin}. Channeling pure {element} energy, "
        f"{name} enters the Nemsis Colosseum as a prized genetic champion. {t_note}"
    )


def resolve_attack_type(family: str) -> str:
    fam_low = family.lower()
    if any(r in fam_low for r in ("tideborn", "aetherian", "umbra", "prismatic")):
        return "Ranged"
    return "Melee"


# The only mutants that currently have art in Assets/Mutants/Sheets. Generating
# free-form mutants without a matching sheet makes every one of them fall back to
# the same handful of sprites, so the generator is anchored to the real art.
ART_PREFIXES = [
    "MagmaGolem", "Merfolk", "AethertechArtillery", "RiftbornExecutioner",
    "TwilightAssassin", "CrystallineSovereign", "RiptideSiren", "AshenWarlord",
    "FrostwaveMyrmidon", "AncientBehemoth",
]


def resolve_sheet_prefix(name: str, mutant_id: str) -> str:
    """Mirror of CharacterStats.resolve_sheet_prefix, by id first then name."""
    by_id = {
        "mutant_085": "MagmaGolem", "mutant_086": "Merfolk", "mutant_006": "AethertechArtillery",
        "mutant_012": "RiftbornExecutioner", "mutant_061": "TwilightAssassin",
        "mutant_063": "CrystallineSovereign", "mutant_093": "RiptideSiren",
        "mutant_057": "AshenWarlord", "mutant_044": "FrostwaveMyrmidon",
        "mutant_010": "AncientBehemoth",
    }
    if mutant_id in by_id:
        return by_id[mutant_id]
    compact = name.replace(" ", "").replace("_", "").replace("-", "").lower()
    mapping = {
        "magmagolem": "MagmaGolem", "tidebornmerfolk": "Merfolk", "merfolk": "Merfolk",
        "aethertechartillery": "AethertechArtillery", "riftbornexecutioner": "RiftbornExecutioner",
        "twilightassassin": "TwilightAssassin", "crystallinesovereign": "CrystallineSovereign",
        "riptidesiren": "RiptideSiren", "ashenwarlord": "AshenWarlord",
        "frostwavemyrmidon": "FrostwaveMyrmidon", "ancientbehemoth": "AncientBehemoth",
    }
    return mapping.get(compact, "")


def generate_mutants(total_count: int = len(ART_PREFIXES), seed: int = 20261207) -> list:
    rng = random.Random(seed)
    used_names = set()
    trait_keys = list(TRAITS.keys())
    mutants = []

    for idx in range(total_count):
        fam_cfg = FAMILIES[idx % len(FAMILIES)]
        family = fam_cfg["family"]
        element = fam_cfg["element"]

        if idx < len(ART_PREFIXES):
            # Name the mutant after the art it will actually draw, so the data and
            # Assets/Mutants/Sheets stay in sync.
            sheet_prefix = ART_PREFIXES[idx]
            candidate = re.sub(r"(?<!^)(?=[A-Z])", " ", sheet_prefix)
            used_names.add(candidate)
        else:
            sheet_prefix = ""
            for _ in range(200):
                prefix = title_clean(rng.choice(fam_cfg["prefixes"]))
                noun = title_clean(rng.choice(fam_cfg["nouns"]))
                candidate = f"{prefix} {noun}"
                if candidate not in used_names:
                    used_names.add(candidate)
                    break
            else:
                candidate = f"{title_clean(fam_cfg['prefixes'][0])} {title_clean(fam_cfg['nouns'][0])} {idx + 1}"
                used_names.add(candidate)

        hp = max(100, min(500, rng.randint(*fam_cfg["hp_range"])))
        attack = max(10, min(80, rng.randint(*fam_cfg["atk_range"])))
        defense = max(0, min(40, rng.randint(*fam_cfg["def_range"])))
        speed = max(10, min(100, rng.randint(*fam_cfg["spd_range"])))
        trait = rng.choice(trait_keys)
        rarity = pick_weighted_rarity(rng)

        mutant_id = f"mutant_{idx + 1:03d}"
        mutants.append({
            "id": mutant_id,
            "name": candidate,
            "sheet_prefix": sheet_prefix or resolve_sheet_prefix(candidate, mutant_id),
            "family": family,
            "attack_type": resolve_attack_type(family),
            "tier": 1,
            "rarity": rarity,
            "level": 1,
            "xp": 0,
            "hp": hp,
            "attack": attack,
            "defense": defense,
            "speed": speed,
            "element": element,
            "trait": trait,
            "lore": build_lore_entry(candidate, family, element, trait, rarity),
        })

    return mutants


def main() -> None:
    repo_root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    data_dir = os.path.join(repo_root, "Data")
    mutants_path = os.path.join(data_dir, "mutants.json")
    game_data_path = os.path.join(data_dir, "game_data.json")

    # Only generates the mutants that have sheets. Pass a larger count explicitly
    # if you want placeholder mutants (they will reuse existing art).
    mutants = generate_mutants(len(ART_PREFIXES))

    with open(mutants_path, "w", encoding="utf-8") as f:
        json.dump({"traits": TRAITS, "rarities": RARITIES, "mutants": mutants}, f, indent=2)

    with open(game_data_path, "r", encoding="utf-8") as f:
        game_data = json.load(f)

    # Strict 7-element RPS matrix (each element beats strong_against for 1.5x and deals 0.5x to weak_against)
    game_data["elements"] = {
        "Pyro": {"color": "#FF5522", "strong_against": ["Terra", "Mecha"], "weak_against": ["Aqua", "Umbra"]},
        "Aqua": {"color": "#1E90FF", "strong_against": ["Pyro", "Prism"], "weak_against": ["Terra", "Aether"]},
        "Terra": {"color": "#55B848", "strong_against": ["Aqua", "Aether"], "weak_against": ["Pyro", "Mecha"]},
        "Aether": {"color": "#FFD86B", "strong_against": ["Umbra", "Aqua"], "weak_against": ["Terra", "Prism"]},
        "Umbra": {"color": "#9B4DFF", "strong_against": ["Prism", "Pyro"], "weak_against": ["Aether", "Mecha"]},
        "Mecha": {"color": "#5CC8D7", "strong_against": ["Terra", "Umbra"], "weak_against": ["Pyro", "Prism"]},
        "Prism": {"color": "#FF66C4", "strong_against": ["Mecha", "Aether"], "weak_against": ["Umbra", "Aqua"]},
    }
    game_data["traits"] = TRAITS
    game_data["rarities"] = RARITIES
    game_data["arena_leagues"] = ARENA_LEAGUES
    game_data["splicing_rules"] = {
        "cost": 1000,
        "required_town_hall_level": 2,
        "hybrids": HYBRID_RECIPES,
    }
    game_data["mutants"] = mutants

    with open(game_data_path, "w", encoding="utf-8") as f:
        json.dump(game_data, f, indent=2)

    print(f"Generated {len(mutants)} mutants with rarities, levels, traits, and 7-element RPS matrix.")


if __name__ == "__main__":
    main()
