#!/usr/bin/env python3
"""Static verification for the rebuilt shop.

Godot is not available in this environment, so this tool proves the things that
would otherwise only fail at runtime:

  1. every `res://` path literal in the shop scripts exists on disk
  2. every GameManager member the shop calls actually exists
  3. ShopData's building/mutant/booster entries resolve to real assets
  4. the worldmap scene still instantiates ShopUI, and its old modal tree is gone

Run from the repo root:  python Scripts/tools/check_shop.py
Exit code 0 means clean.
"""
from __future__ import annotations

import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SHOP_SCRIPTS = [
    "Scenes/shop_ui.gd",
    "Scripts/UI/ShopData.gd",
    "Scripts/UI/ShopTheme.gd",
]
GAMEMANAGER = "GameManager.gd"
WORLDMAP = "Scenes/worldmap.tscn"

failures: list[str] = []
notes: list[str] = []


def fail(msg: str) -> None:
    failures.append(msg)


def res_to_path(res_path: str) -> str:
    return os.path.join(ROOT, res_path.replace("res://", ""))


def read(path: str) -> str:
    with open(os.path.join(ROOT, path), encoding="utf-8") as handle:
        return handle.read()


# Optional art: guarded by ResourceLoader.exists() at runtime, with a drawn
# fallback, so a missing file is a degraded look rather than a broken screen.
OPTIONAL_ART: set[str] = set()


def check_asset_paths() -> None:
    """Every res:// literal in the shop scripts must resolve."""
    for script in SHOP_SCRIPTS:
        if not os.path.exists(os.path.join(ROOT, script)):
            fail(f"missing script {script}")
            continue
        source = read(script)
        for match in re.finditer(r'"(res://[^"]+)"', source):
            path = match.group(1)
            # Paths built from constants are checked through ShopData below.
            if os.path.basename(path) in OPTIONAL_ART:
                continue
            if not os.path.exists(res_to_path(path)):
                fail(f"{script}: res:// path does not exist -> {path}")


def game_manager_vars() -> set[str]:
    source = read(GAMEMANAGER)
    return set(re.findall(r"^var ([A-Za-z_][A-Za-z0-9_]*)", source, re.M))


def game_manager_members() -> tuple[set[str], set[str]]:
    source = read(GAMEMANAGER)
    funcs = set(re.findall(r"^func ([A-Za-z_][A-Za-z0-9_]*)", source, re.M))
    signals = set(re.findall(r"^signal ([A-Za-z_][A-Za-z0-9_]*)", source, re.M))
    return funcs, signals


def check_game_manager_calls() -> None:
    """Any GameManager.x or GameManager.x.connect must exist."""
    funcs, signals = game_manager_members()
    known = funcs | signals
    for script in SHOP_SCRIPTS:
        source = read(script)
        for match in re.finditer(r"GameManager\.([A-Za-z_][A-Za-z0-9_]*)", source):
            member = match.group(1)
            if member in game_manager_vars():
                continue
            if member not in known:
                fail(f"{script}: GameManager.{member} does not exist")
    # Signals connected in the shop must be real signals.
    for script in SHOP_SCRIPTS:
        source = read(script)
        for match in re.finditer(r"GameManager\.([A-Za-z_][A-Za-z0-9_]*)\.connect", source):
            signal_name = match.group(1)
            if signal_name not in signals:
                fail(f"{script}: GameManager.{signal_name} is not a signal")


def check_shop_data() -> None:
    """ShopData's declared content must resolve to real files."""
    path = os.path.join(ROOT, "Scripts/UI/ShopData.gd")
    source = read("Scripts/UI/ShopData.gd")

    # Section icons.
    for match in re.finditer(r'"icon":\s*"([^"]+)"', source):
        icon = match.group(1)
        full = os.path.join(ROOT, "Assets/UI/Theme", icon)
        if not os.path.exists(full):
            fail(f"ShopData: section icon missing -> {icon}")

    # Building cards: scene must have a .tscn and an art png.
    scenes = re.findall(r'"scene":\s*"([^"]+)"', source)
    arts = re.findall(r'"art":\s*"([^"]+)"', source)
    for scene in scenes:
        tscn = os.path.join(ROOT, "Scenes/Buildings", f"{scene}.tscn")
        if not os.path.exists(tscn):
            fail(f"ShopData: no building scene for {scene}")
    for art in arts:
        png = os.path.join(ROOT, "Assets/Buildings", art)
        if not os.path.exists(png):
            fail(f"ShopData: missing building art {art}")
    if len(scenes) != len(arts):
        fail("ShopData: building cards have mismatched scene/art counts")

    # Mutant cards: larva art must exist.
    for match in re.finditer(r'"larva":\s*"([^"]+)"', source):
        larva = match.group(1)
        full = os.path.join(ROOT, "Assets/UI/Theme", larva)
        if not os.path.exists(full):
            fail(f"ShopData: missing larva art {larva}")

    # Booster item ids must exist in the GameManager catalogue.
    gm = read(GAMEMANAGER)
    for match in re.finditer(r'"item":\s*"([^"]+)"', source):
        item = match.group(1)
        if f'"{item}"' not in gm:
            fail(f"ShopData: booster item '{item}' is not in the GameManager inventory catalogue")

    notes.append(f"ShopData: {len(scenes)} building cards, {len(arts)} art files")


def check_mutant_rig_assets() -> None:
    """Identity -> rig/motion pairs in shop_ui.gd must exist and agree with the
    rig JSON's own name, so the preview cannot silently show the wrong mutant."""
    source = read("Scenes/shop_ui.gd")
    block = re.search(r"const MUTANT_ART[^{]*\{(.*?)\n\}", source, re.S)
    if not block:
        fail("shop_ui.gd: MUTANT_ART table not found")
        return
    pairs = re.findall(
        r'"([^"]+)":\s*\{\s*"rig":\s*"([^"]+)",\s*"motion":\s*"([^"]+)"',
        block.group(1),
    )
    if not pairs:
        fail("shop_ui.gd: MUTANT_ART has no entries")
    for identity, rig, motion in pairs:
        for label, path in (("rig", rig), ("motion", motion)):
            if not os.path.exists(res_to_path(path)):
                fail(f"MUTANT_ART[{identity}]: missing {label} {path}")
        if os.path.exists(res_to_path(rig)):
            data = json.loads(read(rig.replace("res://", "")))
            declared = str(data.get("name", ""))
            # Rig JSONs carry a compact name ("WolfskinWarden"); the shop keys
            # cards by display name ("Wolfskin Warden").
            normalise = lambda value: re.sub(r"[^a-z0-9]", "", value.lower())
            if declared and normalise(declared) != normalise(identity):
                fail(f"MUTANT_ART[{identity}]: rig declares name '{declared}'")
    notes.append(f"MUTANT_ART: {', '.join(p[0] for p in pairs)}")


def check_worldmap_scene() -> None:
    """ShopUI must still be instanced, and the legacy modal tree must be gone."""
    source = read(WORLDMAP)
    if 'name="ShopUI"' not in source:
        fail("worldmap.tscn: ShopUI node missing")
    for legacy in ("PanelContainer", "TabContainer", "HeaderBar", "GoldMineButton"):
        if re.search(rf'\[node name="{legacy}"[^\]]*parent="ShopUI', source):
            fail(f"worldmap.tscn: legacy shop node still present -> {legacy}")
    # ShopUI is now its own scene; the world map must instance it rather than
    # declaring a bare CanvasLayer with an inline script.
    if 'instance=ExtResource("4_shp1")' not in source:
        fail("worldmap.tscn: ShopUI must instance res://Scenes/ShopUI.tscn")
    if re.search(r'\[node name="ShopUI" type="CanvasLayer"', source):
        fail("worldmap.tscn: ShopUI still declared inline instead of instanced")
    for path in ("Scenes/ShopUI.tscn", "Scenes/shop_ui.gd"):
        if not os.path.exists(os.path.join(ROOT, path)):
            fail(f"missing shop scene file -> {path}")
    scene = read("Scenes/ShopUI.tscn")
    if 'path="res://Scenes/shop_ui.gd"' not in scene:
        fail("ShopUI.tscn: does not attach shop_ui.gd")
    # Godot's UID decoder accepts at most 13 characters and silently drops the
    # rest, which would make the scene resolve to a different uid.
    m = re.search(r'uid="uid://([^"]+)"', scene)
    if m and len(m.group(1)) > 13:
        fail(f"ShopUI.tscn: uid '{m.group(1)}' is {len(m.group(1))} chars, max 13")


def check_stylebox_geometry() -> None:
    """Patch margins must be smaller than the authored textures, otherwise the
    9-slice pinches itself and the frame renders inside out."""
    source = read("Scripts/UI/ShopTheme.gd")
    pairs = [
        ("CARD_FRAME_SIZE", "CARD_MARGIN"),
        ("BTN_PRIMARY_SIZE", "BTN_MARGIN_PRIMARY"),
        ("BTN_UPGRADE_SIZE", "BTN_MARGIN_UPGRADE"),
        ("BTN_GHOST_SIZE", "BTN_MARGIN_GHOST"),
    ]
    for size_name, margin_name in pairs:
        size_m = re.search(rf"{size_name}\s*:=\s*Vector2\(([\d.]+),\s*([\d.]+)\)", source)
        margin_m = re.search(rf"{margin_name}\s*:=\s*Vector4\(([\d.]+),\s*([\d.]+),\s*([\d.]+),\s*([\d.]+)\)", source)
        if not size_m or not margin_m:
            fail(f"ShopTheme: could not read {size_name}/{margin_name}")
            continue
        w, h = float(size_m.group(1)), float(size_m.group(2))
        left, top, right, bottom = (float(margin_m.group(i)) for i in range(1, 5))
        if left + right >= w:
            fail(f"ShopTheme: {margin_name} horizontal margins exceed {size_name}.x")
        if top + bottom >= h:
            fail(f"ShopTheme: {margin_name} vertical margins exceed {size_name}.y")
    notes.append("ShopTheme: 9-slice margins are inside every authored texture")


def check_rig_preview_is_driven() -> None:
    """MutantRig's AnimationPlayer uses ANIMATION_CALLBACK_MODE_PROCESS_MANUAL.
    If the shop adds a rig but never advances it, cards render frozen."""
    rig_source = read("Scripts/Mutants/MutantRig.gd")
    manual = "ANIMATION_CALLBACK_MODE_PROCESS_MANUAL" in rig_source
    shop = read("Scenes/shop_ui.gd")
    drives = re.search(r"rig\.advance\(delta\)", shop) is not None
    builds = "MutantRig.new()" in shop
    if builds and manual and not drives:
        fail("ShopUI builds a MutantRig but never calls advance(delta); "
             "manual-mode rigs would freeze on frame 0")
    notes.append("rig preview: manual-mode clock is driven per frame")


def main() -> int:
    check_asset_paths()
    check_game_manager_calls()
    check_shop_data()
    check_mutant_rig_assets()
    check_worldmap_scene()
    check_stylebox_geometry()
    check_rig_preview_is_driven()

    for note in notes:
        print(f"  note: {note}")
    if failures:
        print(f"\nFAIL: {len(failures)} problem(s)")
        for item in failures:
            print(f"  - {item}")
        return 1
    print("\nPASS: shop scripts, assets, GameManager members and 9-slice geometry all resolve")
    return 0


if __name__ == "__main__":
    sys.exit(main())
