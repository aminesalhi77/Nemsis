#!/usr/bin/env python3
"""
Generates 100 unique mutant characters across all 7 Nemsis families
and writes them to Data/mutants.json (and syncs Data/game_data.json).
"""
import json
import os
import random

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
            "Pelagic", "Brineborn", "Siren's", "leviathan", "Frostwave"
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
            "hemoth", "Druid", "Keeper", "Protector", "Watcher",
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
            "Warmachine", "Construct", "strider", "Bastion", "mech",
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


def title_clean(word: str) -> str:
    return word[0].upper() + word[1:]


def generate_mutants(total_count: int = 100, seed: int = 20261207) -> list:
    rng = random.Random(seed)
    used_names = set()
    mutants = []

    for idx in range(total_count):
        fam_cfg = FAMILIES[idx % len(FAMILIES)]
        family = fam_cfg["family"]
        element = fam_cfg["element"]

        # Pick a unique epic two-word name
        for _ in range(200):
            prefix = title_clean(rng.choice(fam_cfg["prefixes"]))
            noun = title_clean(rng.choice(fam_cfg["nouns"]))
            if noun == "Hemoth":
                noun = "Behemoth"
            candidate = f"{prefix} {noun}"
            if candidate not in used_names:
                used_names.add(candidate)
                break
        else:
            candidate = f"{title_clean(fam_cfg['prefixes'][0])} {title_clean(fam_cfg['nouns'][0])} {idx + 1}"
            used_names.add(candidate)

        hp = rng.randint(*fam_cfg["hp_range"])
        attack = rng.randint(*fam_cfg["atk_range"])
        defense = rng.randint(*fam_cfg["def_range"])
        speed = rng.randint(*fam_cfg["spd_range"])

        # Clamp strictly to prompt specifications
        hp = max(100, min(500, hp))
        attack = max(10, min(80, attack))
        defense = max(0, min(40, defense))
        speed = max(10, min(100, speed))

        mutants.append({
            "id": f"mutant_{idx + 1:03d}",
            "name": candidate,
            "family": family,
            "hp": hp,
            "attack": attack,
            "defense": defense,
            "speed": speed,
            "element": element,
        })

    return mutants


def main() -> None:
    repo_root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    data_dir = os.path.join(repo_root, "Data")
    mutants_path = os.path.join(data_dir, "mutants.json")
    game_data_path = os.path.join(data_dir, "game_data.json")

    mutants = generate_mutants(100)

    with open(mutants_path, "w", encoding="utf-8") as f:
        json.dump({"mutants": mutants}, f, indent=2)

    with open(game_data_path, "r", encoding="utf-8") as f:
        game_data = json.load(f)

    # Ensure all 7 family elements exist with vibrant colors & rock-paper-scissors counters
    game_data["elements"] = {
        "Pyro": {"color": "#FF5522", "counter_element": "Terra"},
        "Aqua": {"color": "#1E90FF", "counter_element": "Pyro"},
        "Terra": {"color": "#55B848", "counter_element": "Aqua"},
        "Aether": {"color": "#FFD86B", "counter_element": "Umbra"},
        "Umbra": {"color": "#9B4DFF", "counter_element": "Prism"},
        "Mecha": {"color": "#5CC8D7", "counter_element": "Aether"},
        "Prism": {"color": "#FF66C4", "counter_element": "Mecha"},
    }
    game_data["mutants"] = mutants

    with open(game_data_path, "w", encoding="utf-8") as f:
        json.dump(game_data, f, indent=2)

    print(f"Generated {len(mutants)} unique mutants in {mutants_path} and synced {game_data_path}.")


if __name__ == "__main__":
    main()
