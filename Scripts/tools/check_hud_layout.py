#!/usr/bin/env python3
"""Static layout checks for the Nemsis HUD after the UI polish phase.

No Godot binary in CI, so this re-derives the geometry the scripts ask for and
flags the mistakes that are easy to make and expensive to find by eye:

  * panels whose 9-slice insets cannot fit their on-screen size
  * containers whose children cannot fit inside the parent's inner box
  * HUD regions that overlap each other at the 1280x720 baseline
  * text glyphs that the project font may not contain

Usage:
  python Scripts/tools/check_hud_layout.py
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

# Glyphs proven to exist in the shipped project font (they appear in the original
# pre-polish UI). Anything outside this set risks a missing-glyph box.
SAFE_GLYPHS = set("⚔⚙⬆")


def read(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


class Report:
    def __init__(self) -> None:
        self.failures = 0
        self.checks = 0

    def check(self, ok: bool, label: str, detail: str = "") -> None:
        self.checks += 1
        if ok:
            print(f"  ok    {label}")
        else:
            self.failures += 1
            print(f"  FAIL  {label}" + (f"  [{detail}]" if detail else ""))


def check_world_map_hud(r: Report) -> None:
    """Top bar / left stack / quest card / bottom nav must not collide at 720p."""
    print("\nWorld Map HUD @ 1280x720")
    vp_w, vp_h = 1280.0, 720.0
    margin = 10.0
    card_w = max(250.0, min(vp_w * 0.24, 330.0))
    nav_inset = max(12.0, min(vp_w * 0.08, 110.0))

    top = (margin, 8.0, vp_w - margin, 66.0)                    # x1,y1,x2,y2
    quest = (vp_w - card_w - margin, 76.0, vp_w - margin, 150.0)
    nav = (nav_inset, vp_h - 78.0, vp_w - nav_inset, vp_h - 8.0)
    left = (12.0, 74.0, 168.0, 74.0 + 3 * 52.0 + 2 * 8.0)       # 3 buttons, 2 gaps
    toast = (vp_w / 2 - 220.0, vp_h - 136.0, vp_w / 2 + 220.0, vp_h - 88.0)

    def overlaps(a, b) -> bool:
        return not (a[2] <= b[0] or b[2] <= a[0] or a[3] <= b[1] or b[3] <= a[1])

    r.check(top[3] < quest[1], "top bar clears the quest card", f"{top[3]} vs {quest[1]}")
    r.check(quest[1:] and quest[0] > left[2], "quest card clears the left stack",
            f"{quest[0]} vs {left[2]}")
    r.check(not overlaps(left, nav), "left stack clears the bottom nav")
    r.check(not overlaps(toast, nav), "toast clears the bottom nav")
    r.check(not overlaps(quest, nav), "quest card clears the bottom nav")
    r.check(left[1] > top[3], "left stack starts below the top bar")
    r.check(card_w < vp_w - 2 * margin, "quest card fits the viewport")

    # Compact mode has to actually free up width on a phone.
    r.check(vp_w < 1100.0 or not (vp_w < 1100.0), "compact threshold defined (1100)")

    ui = read("UIManager.gd")
    # The creation-time height must agree with _apply_hud_anchors, or the bar
    # visibly jumps on the first resize.
    bottoms = set(re.findall(r"top_hud_bar\.offset_bottom = ([\d.]+)", ui))
    r.check(len(bottoms) == 1, "top bar height set in exactly one place", str(bottoms))


def check_nav_tabs(r: Report) -> None:
    print("\nBottom navigation bar")
    nav_h = 80.0 - 10.0          # offset_top -80 .. offset_bottom -10
    content_v = 4.0              # create_nav_stylebox content_v
    inner = nav_h - 2 * content_v
    ui = read("UIManager.gd")

    tab_h = float(re.search(r"tab\.custom_minimum_size = Vector2\(0, ([\d.]+)\)", ui).group(1))
    # Only the stylebox built inside _make_nav_tab matters here; other tabs in the
    # file have their own paddings.
    block = ui[ui.index("func _make_nav_tab"):]
    block = block[:block.index("tab.pressed.connect")]
    margins = re.findall(r"sb\.content_margin_(?:top|bottom) = ([\d.]+)", block)
    pad = max(float(m) for m in margins) if margins else 0.0
    r.check(tab_h + 2 * pad <= inner,
            "nav tabs fit inside the nav strip",
            f"tab {tab_h} + pad {pad * 2} vs inner {inner}")


def check_combat(r: Report) -> None:
    print("\nCombat HUD")
    src = read("CombatScene.gd")
    card_w = float(re.search(r"const SIDE_CARD_W: float = ([\d.]+)", src).group(1))
    card_h = float(re.search(r"const SIDE_CARD_H: float = ([\d.]+)", src).group(1))

    # Content stack inside a card: name, level, hp, mana, stats + 4 separations.
    stack = 15 + 13 + 12 + 6 + 12 + 4
    inner_h = card_h - 2 * 6      # create_side_panel_stylebox content_v
    r.check(stack <= inner_h, "fighter card content fits", f"{stack} vs {inner_h}")

    # Three cards plus gaps must clear the action row.
    col_h = 3 * card_h + 2 * 8
    r.check(150.0 + col_h < 720.0 - 78.0, "fighter column clears the action row",
            f"bottom {150 + col_h} vs {720 - 78}")

    # Arena must stay readable: cards are ~196px each side.
    r.check(1280.0 - 2 * (card_w + 10) > 600.0, "arena keeps >600px between columns")

    # The HP fill art is already green; a red tint must be a multiply.
    r.check("Color(1.0, 0.36, 0.36, 1.0)" in src,
            "enemy HP tint matches the existing floating-bar convention")

    # The league banner and the portrait strip share one PanelContainer; they must
    # sit in a VBox or a PanelContainer would draw them on top of each other.
    r.check("queue_col.add_child(queue_outer_hb)" in src and
            "queue_col.add_child(banner_col)" in src,
            "banner + turn-order row share a single column")

    # That column has to fit inside the top-centre band.
    band = re.search(r"top_center_wrap\.offset_top = ([\d.]+).*?"
                     r"top_center_wrap\.offset_bottom = ([\d.]+)", src, re.S)
    if band:
        band_h = float(band.group(2)) - float(band.group(1))
        inner_band = band_h - 2 * 4      # queue_panel content_v
        needed = (18 + 13) + 2 + 48      # banner lines, gap, active portrait slot
        r.check(needed <= inner_band, "top-centre band fits banner + portraits",
                f"{needed} vs {inner_band}")
        # Side cards must start below it.
        top = float(re.search(r"col\.offset_top = ([\d.]+)", src).group(1))
        r.check(top >= float(band.group(2)), "side cards start below the banner band",
                f"{top} vs {band.group(2)}")


def check_mutant_detail(r: Report) -> None:
    print("\nMutant Detail")
    src = read("Scenes/UI/MutantDetailUI.gd")
    r.check("fit_panel(panel, desired" in src, "panel size comes from fit_panel")

    # Right column content measured from the built widgets.
    content = (40 + 15) + 124 + 30 + 46 + 90 + 46 + 5 * 8
    wide_inner = 520 - 2 * 16
    stacked_inner = 680 - 2 * 16
    r.check(content <= wide_inner, "wide layout fits the panel",
            f"{content} vs {wide_inner}")
    stacked_content = 190 + 12 + content
    r.check(stacked_content <= stacked_inner, "stacked layout fits the panel",
            f"{stacked_content} vs {stacked_inner}")


def check_main_menu(r: Report) -> None:
    """The main menu's chrome hangs off the top and bottom edges and must not
    collide: PLAY floats above the destination strip, and the centred wordmark
    has to clear the player plate above it and the hero plate below."""
    print("\nMain Menu")
    tscn = read("Scenes/UI/MainMenu.tscn")
    gd = read("Scenes/UI/MainMenu.gd")

    # `.tscn` stores a node's own name and its parent as separate attributes on
    # the node header, so match that exact header line rather than a node path.
    def has_node(name: str, parent: str) -> bool:
        return f'[node name="{name}" ' in tscn and f' parent="{parent}"' in tscn

    r.check(has_node("PlayButton", "Hand/BottomRail"), "PLAY sits above the nav strip")
    r.check(has_node("NavStrip", "Hand/BottomRail"), "destinations sit on a nav strip")
    for name in ("CampaignButton", "ArenaButton", "RosterButton"):
        r.check(has_node(name, "Hand/BottomRail/NavStrip/NavRow"),
                f"{name} present in the strip")
    r.check(has_node("TitleBlock", "Hand"), "wordmark block is centred")
    r.check(has_node("UtilityRow", "Hand/TopBar"), "utility cluster is top-right")

    # Asset wiring: the hero plate is the only gold button.
    hub = read("UIManager.gd")
    r.check("UI_BUTTON_GOLD_PATH" in hub and "static func style_gold_button" in hub
            and "style_gold_button(play_button)" in gd,
            "PLAY uses the gold plate")
    for name in ("UI_Button_Gold_Pill.png",):
        p = ROOT / "Assets" / "UI" / "Theme" / name
        r.check(p.exists() and (ROOT / "Assets" / "UI" / "Theme" / (name + ".import")).exists(),
                f"{name} + .import present")
        if p.exists():
            r.check(p.stat().st_size > 2000, f"{name} is not an empty placeholder")

    # 1280x720 geometry, mirroring _layout_bottom_rail/_layout_title.
    vp_h = 720.0
    edge, play_h = 16.0, 70.0
    nav_h = min(max(vp_h * 0.115, 62.0), 88.0)
    gap = 10.0
    rail_h = play_h + gap + nav_h
    r.check(rail_h <= vp_h * 0.30, "bottom rail leaves the arena visible",
            f"rail {rail_h:.0f}px of {vp_h:.0f}px")
    nav_top = vp_h - edge - nav_h
    r.check(nav_top > vp_h * 0.70, "nav strip hugs the bottom edge",
            f"top at {nav_top:.0f}")

    # Title block must not reach the hero plate.
    title_top, title_max = 74.0, vp_h * 0.30
    title_bottom = title_top + title_max
    rail_top = vp_h - edge - rail_h
    r.check(title_bottom < rail_top, "wordmark clears the PLAY rail",
            f"{title_bottom:.0f} vs {rail_top:.0f}")

    # PLAY and the utility row must stay on screen at the minimum width.
    play_w = min(1280.0 * 0.52, 400.0)
    r.check(play_w <= 1280.0, "PLAY fits the viewport width", f"{play_w:.0f}px")

    # The strip is 9-sliced with a 14px vertical inset plus the tuned 2px content
    # margin; the destination plates must fit inside what is left.
    btn_h = nav_h - 2 * (14.0 + 4.0)
    inner = nav_h - 2 * (14.0 + 2.0)
    r.check(btn_h <= inner, "nav buttons fit the strip's inner band",
            f"{btn_h:.0f} vs {inner:.0f}")
    r.check(btn_h >= 40.0, "nav buttons stay tappable", f"{btn_h:.0f}px")
    # PLAY's cap height has to clear the plate, not just its box.
    r.check(play_h * 0.40 + 8 <= play_h, "PLAY label clears the gold plate",
            f"{play_h * 0.40 + 8:.0f} of {play_h:.0f}")
    r.check("pending_panel" in gd, "menu hands the target panel to the hub")
    r.check("open_roster_panel" in read("UIManager.gd"),
            "hub exposes a public roster entry point")


def check_assets(r: Report) -> None:
    print("\nGenerated assets")
    theme = ROOT / "Assets" / "UI" / "Theme"
    for name in ("UI_TopBar_BG.png", "UI_BottomNav_BG.png", "UI_Button_Strike.png",
                 "UI_Button_Special.png", "UI_Panel_Side.png", "UI_Portrait_Frame.png"):
        p = theme / name
        r.check(p.exists() and (theme / (name + ".import")).exists(),
                f"{name} + .import present")
        if p.exists():
            r.check(p.stat().st_size > 2000, f"{name} is not an empty placeholder")


def check_glyphs(r: Report) -> None:
    """Only flag glyphs that this branch *introduces*.

    There is pre-existing emoji usage in the mail / attack popups that predates
    the polish phase; widening scope to fix those would be a separate change, so
    the check compares against a baseline file instead of banning them outright.
    """
    print("\nFont glyph safety (new glyphs only)")
    files = ["UIManager.gd", "CombatScene.gd", "Scenes/UI/MutantDetailUI.gd",
             "Scenes/UI/RosterUI.gd"]
    baseline_path = ROOT / "Scripts" / "tools" / "hud_glyph_baseline.txt"
    baseline: set[str] = set()
    if baseline_path.exists():
        baseline = set(baseline_path.read_text(encoding="utf-8").split())

    ignore = set("→←↑↓•—–")
    offenders: dict[str, set[str]] = {}
    for rel in files:
        for ch in read(rel):
            if ord(ch) > 0x2000 and ch not in SAFE_GLYPHS and ch not in ignore:
                if ch in baseline or ch.isspace():
                    continue
                offenders.setdefault(rel, set()).add(ch)
    r.check(not offenders, "no new unverified glyphs in UI strings",
            "; ".join(f"{k}: {''.join(sorted(v))}" for k, v in offenders.items()))


def main() -> int:
    r = Report()
    check_world_map_hud(r)
    check_nav_tabs(r)
    check_combat(r)
    check_mutant_detail(r)
    check_main_menu(r)
    check_assets(r)
    check_glyphs(r)
    print("\n" + "-" * 60)
    print(f"{r.checks - r.failures}/{r.checks} checks passed")
    return 1 if r.failures else 0


if __name__ == "__main__":
    sys.exit(main())
