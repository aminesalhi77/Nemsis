#!/usr/bin/env python3
"""Render shop layout mockups from the real art on disk.

Design-phase tool: produces the concept screens in Docs/Shop/ so the layout can
be reviewed before any Godot scene code is written.

    python Scripts/tools/preview_shop_layout.py

Everything is drawn at 1920x1080 (the project's UI reference resolution).
"""
import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
W, H = 1920, 1080
GOLD = (255, 206, 94)
GOLD_D = (170, 122, 32)
CREAM = (255, 241, 206)

NAV_H = 168          # bottom navigation band
CONTENT_TOP = 100


def _font(size, bold=True):
    name = "DejaVuSans-Bold.ttf" if bold else "DejaVuSans.ttf"
    path = os.path.join("/usr/share/fonts/truetype/dejavu", name)
    if os.path.exists(path):
        return ImageFont.truetype(path, size)
    return ImageFont.load_default()


def fb(size):
    return _font(size, True)


def fr(size):
    return _font(size, False)


def stage():
    """Backdrop, cover-fitted to 1920x1080, with a light veil for contrast."""
    bd = Image.open(f"{ROOT}/Assets/UI/Theme/Shop_Backdrop.png").convert("RGBA")
    scale = max(W / bd.width, H / bd.height)
    bd = bd.resize((int(bd.width * scale) + 1, int(bd.height * scale) + 1), Image.LANCZOS)
    x = (bd.width - W) // 2
    y = (bd.height - H) // 2
    base = bd.crop((x, y, x + W, y + H)).convert("RGBA")
    draw = ImageDraw.Draw(base, "RGBA")
    draw.rectangle([0, 0, W, H], fill=(12, 5, 20, 74))
    return base, draw


def rr(draw, box, radius, fill=None, outline=None, width=2):
    draw.rounded_rectangle(box, radius=radius, fill=fill, outline=outline, width=width)


# Buildings · Mutants · Decor · Armory · Boosters · (6th unresolved)
# Five sections, one Buildings section, Mutants and Larvae are the same thing.
CATS = [
    ("Buildings", "Icon_Cat_Buildings.png"),
    ("Mutants", "Icon_Cat_Mutants.png"),
    ("Decor", "Icon_Cat_Decor.png"),
    ("Armory", "Icon_Cat_Armory.png"),
    ("Boosters", "Icon_Cat_Boosters.png"),
]


def top_bar(draw):
    draw.rectangle([0, 0, W, CONTENT_TOP], fill=(18, 8, 30, 238))
    draw.line([0, CONTENT_TOP, W, CONTENT_TOP], fill=GOLD_D + (255,), width=3)
    rr(draw, [726, 16, 1194, 86], 18, fill=(46, 20, 66, 255), outline=GOLD + (255,), width=3)
    draw.text((960, 51), "EMPIRE SHOP", font=fb(42), fill=GOLD, anchor="mm")

    draw.ellipse([1262, 32, 1300, 70], fill=(255, 196, 60, 255), outline=(150, 105, 12, 255), width=3)
    draw.text((1318, 51), "24,500", font=fb(32), fill=CREAM, anchor="lm")
    rr(draw, [1470, 28, 1520, 74], 12, fill=(110, 190, 84, 255), outline=(205, 255, 160, 255), width=2)
    draw.text((1495, 51), "+", font=fb(32), fill=(255, 255, 255), anchor="mm")

    draw.polygon([(1578, 28), (1598, 51), (1578, 74), (1558, 51)],
                 fill=(120, 225, 255, 255), outline=(40, 120, 170, 255))
    draw.text((1614, 51), "1,280", font=fb(32), fill=CREAM, anchor="lm")
    rr(draw, [1762, 28, 1812, 74], 12, fill=(110, 190, 84, 255), outline=(205, 255, 160, 255), width=2)
    draw.text((1787, 51), "+", font=fb(32), fill=(255, 255, 255), anchor="mm")

    rr(draw, [1846, 20, 1896, 80], 14, fill=(196, 44, 58, 255), outline=(255, 150, 140, 255), width=3)
    draw.line([1858, 32, 1874, 68], fill=(255, 240, 235, 255), width=7)
    draw.line([1874, 32, 1858, 68], fill=(255, 240, 235, 255), width=7)


def bottom_nav(base, draw, active):
    """Horizontal category slider pinned to the bottom edge."""
    top = H - NAV_H
    draw.rectangle([0, top, W, H], fill=(16, 7, 28, 246))
    draw.line([0, top, W, top], fill=GOLD_D + (255,), width=3)

    slot_w = 236
    total = slot_w * len(CATS)
    x0 = (W - total) // 2

    for i, (name, icon) in enumerate(CATS):
        on = name == active
        cx = x0 + i * slot_w + slot_w // 2
        if on:
            rr(draw, [cx - slot_w // 2 + 10, top + 10, cx + slot_w // 2 - 10, H - 10],
               20, fill=(122, 30, 112, 255), outline=GOLD + (255,), width=3)
            # slide indicator notch
            draw.polygon([(cx - 16, top - 2), (cx + 16, top - 2), (cx, top + 20)],
                         fill=GOLD + (255,))
        ic = Image.open(f"{ROOT}/Assets/UI/Theme/{icon}").convert("RGBA").resize((66, 66), Image.LANCZOS)
        base.alpha_composite(ic, (cx - 33, top + 24))
        draw.text((cx, top + 120), name, font=fb(23) if on else fr(23),
                  fill=GOLD if on else (208, 194, 226), anchor="mm")


def header(draw, title, subtitle):
    draw.text((84, 150), title, font=fb(44), fill=CREAM, anchor="lm")
    draw.text((84, 192), subtitle, font=fr(23), fill=(200, 182, 222), anchor="lm")


CW, CH, CARD_Y = 404, 640, 216
STEP = CW + 28
X0 = 84


def card_shell(draw, cx, rarity_col, featured=False, dim=False):
    lift = -10 if featured else 0
    box = [cx, CARD_Y + lift, cx + CW, CARD_Y + CH + lift]
    fill = (26, 12, 40, 244) if not dim else (24, 12, 34, 232)
    draw.rounded_rectangle(box, radius=24, fill=fill,
                           outline=(rarity_col if featured else GOLD_D) + (255,),
                           width=5 if featured else 3)
    return lift


def art_well(base, draw, cx, lift, height, art=None, art_path=None, pad=28):
    box = [cx + 16, CARD_Y + 16 + lift, cx + CW - 16, CARD_Y + 16 + height + lift]
    draw.rounded_rectangle(box, radius=18, fill=(44, 20, 66, 255),
                           outline=GOLD_D + (255,), width=2)
    if art_path:
        im = Image.open(f"{ROOT}/Assets/{art_path}").convert("RGBA")
        im.thumbnail((CW - pad * 2, height - pad), Image.LANCZOS)
        base.alpha_composite(im, (cx + (CW - im.width) // 2,
                                  CARD_Y + 16 + lift + (height - im.height) // 2))
    elif art:
        a = Image.open(f"{ROOT}/Assets/UI/Theme/{art}").convert("RGBA")
        a = a.resize((height - 70, height - 70), Image.LANCZOS)
        base.alpha_composite(a, (cx + (CW - a.width) // 2,
                                 CARD_Y + 16 + lift + (height - a.height) // 2))
    return box


_BTN_CACHE = {}


def _btn_art(name):
    if name not in _BTN_CACHE:
        _BTN_CACHE[name] = Image.open(f"{ROOT}/Assets/UI/Theme/{name}").convert("RGBA")
    return _BTN_CACHE[name]


def button(base, draw, cx, y, w, h, text, kind="primary", gem=False):
    """Stretch real button art and overlay its label."""
    art = _btn_art({"primary": "UI_Btn_Primary.png",
                    "upgrade": "UI_Btn_Upgrade.png",
                    "ghost": "UI_Btn_Ghost.png"}[kind])
    pad = 12
    scaled = art.resize((w + pad * 2, h + pad * 2), Image.LANCZOS)
    base.alpha_composite(scaled, (cx - pad, y - pad))
    if gem:
        gx = cx + 44
        draw.polygon([(gx, y + h // 2 - 20), (gx + 17, y + h // 2), (gx, y + h // 2 + 20),
                      (gx - 17, y + h // 2)],
                     fill=(120, 225, 255, 255), outline=(40, 120, 170, 255))
        tx = cx + w // 2 + 18
    else:
        tx = cx + w // 2
    ink = (46, 26, 6) if kind != "ghost" else (206, 194, 220)
    draw.text((tx, y + h // 2), text, font=fb(33), fill=ink, anchor="mm")


def price_button(base, draw, cx, y, text, enabled=True, gem=False):
    button(base, draw, cx + 22, y, CW - 44, 88, text,
           kind="primary" if enabled else "ghost", gem=gem)


def build_buildings(base, draw):
    top_bar(draw)
    bottom_nav(base, draw, "Buildings")
    header(draw, "BUILDINGS", "Buy once, then tap to upgrade — each level raises output")

    items = [
        ("Gold Mine", "gold mine.png", (196, 150, 30), "25 Gold / 5s", "2x2", "BUY", "150", True),
        ("Mana Well", "mana well.png", (196, 150, 30), "20 Mana / 5s", "2x2", "BUY", "250", True),
        ("Blacksmith", "blacksmith.png", (196, 150, 30), "War Forge  +10 Style", "2x2", "OWNED", "Lv 2", False),
        ("Defense Tower", "defense tower.png", (196, 150, 30), "Bastion  +10 Style", "1x1", "BUY", "250", False),
    ]
    for i, (name, art, col, desc, size, state, price, affordable) in enumerate(items):
        cx = X0 + i * STEP
        owned = state == "OWNED"
        lift = card_shell(draw, cx, (110, 220, 140) if owned else col, featured=owned)
        art_well(base, draw, cx, lift, 340, art_path=f"Buildings/{art}")

        # footprint chip
        rr(draw, [cx + 16, CARD_Y + 300 + lift, cx + 112, CARD_Y + 338 + lift], 12,
           fill=(12, 6, 22, 255), outline=GOLD + (255,), width=2)
        draw.text((cx + 64, CARD_Y + 319 + lift), size, font=fb(21), fill=GOLD, anchor="mm")

        # level pips for owned buildings
        if owned:
            rr(draw, [cx + CW - 150, CARD_Y + 300 + lift, cx + CW - 16, CARD_Y + 338 + lift], 12,
               fill=(18, 40, 26, 255), outline=(120, 220, 150, 255), width=2)
            draw.text((cx + CW - 83, CARD_Y + 319 + lift), "Lv 2  ●●○", font=fb(20),
                      fill=(150, 235, 175), anchor="mm")

        draw.text((cx + CW // 2, CARD_Y + 386 + lift), name, font=fb(32), fill=CREAM, anchor="mm")
        draw.text((cx + CW // 2, CARD_Y + 424 + lift), desc, font=fr(22),
                  fill=(196, 178, 218), anchor="mm")

        if owned:
            button(base, draw, cx + 22, CARD_Y + 468 + lift, CW - 44, 88,
                   "UPGRADE  →  Lv 3", kind="upgrade")
            draw.text((cx + CW // 2, CARD_Y + 596 + lift), "Tap the building in the sanctuary",
                      font=fr(20), fill=(150, 190, 165), anchor="mm")
        else:
            price_button(base, draw, cx, CARD_Y + 468 + lift, price, enabled=affordable)

    # horizontal slide arrows
    for ax, ch in [(52, "<"), (W - 52, ">")]:
        draw.ellipse([ax - 26, 500, ax + 26, 558], fill=(20, 8, 32, 255),
                     outline=GOLD + (255,), width=3)
        draw.text((ax, 528), ch, font=fb(32), fill=GOLD, anchor="mm")

    for i in range(len(items)):
        px = X0 + CW // 2 + i * STEP
        draw.ellipse([px - 9, H - NAV_H - 30, px + 9, H - NAV_H - 12],
                     fill=GOLD + (255,) if i == 0 else (88, 68, 108, 255))
    return base


def build_mutants(base, draw):
    top_bar(draw)
    bottom_nav(base, draw, "Mutants")
    header(draw, "MUTANTS", "Larvae hatch these — tap a card to watch it idle or flex")

    mons = [
        ("Cheester", "Rare", (90, 200, 255), "Mechatron", "Mutants/Cheester/Cheester_Keyed.png",
         "Larva_Cheester.png"),
        ("Crystalline Sovereign", "Legendary", (255, 186, 70), "Prismatic",
         "Mutants/CrystallineSovereign/Sovereign_Keyed.png", "Larva_Sovereign.png"),
        ("Wolfskin Warden", "Epic", (196, 120, 255), "Beastkin",
         "Mutants/WolfskinWarden/WolfskinWarden_Keyed.png", "Larva_WolfskinWarden.png"),
    ]
    for i, (name, rarity, col, family, master, larva) in enumerate(mons):
        cx = X0 + i * STEP
        lift = card_shell(draw, cx, col, featured=True)
        art_well(base, draw, cx, lift, 400, art_path=master, pad=44)

        # idle/flex play badge
        draw.ellipse([cx + 34, CARD_Y + 34 + lift, cx + 112, CARD_Y + 112 + lift],
                     fill=(12, 6, 20, 220), outline=GOLD + (255,), width=3)
        draw.polygon([(cx + 62, CARD_Y + 58 + lift), (cx + 62, CARD_Y + 88 + lift),
                      (cx + 92, CARD_Y + 73 + lift)], fill=GOLD + (255,))

        # rarity chip
        rr(draw, [cx + 16, CARD_Y + 362 + lift, cx + 178, CARD_Y + 400 + lift], 12,
           fill=(12, 6, 20, 255), outline=col + (255,), width=2)
        draw.text((cx + 97, CARD_Y + 381 + lift), rarity.upper(), font=fb(21), fill=col, anchor="mm")

        # larva medallion, bottom-right of the art well
        mcx, mcy, mr = cx + CW - 68, CARD_Y + 340 + lift, 62
        draw.ellipse([mcx - mr - 10, mcy - mr - 10, mcx + mr + 10, mcy + mr + 10],
                     fill=(16, 7, 26, 255), outline=GOLD + (255,), width=4)
        draw.ellipse([mcx - mr - 2, mcy - mr - 2, mcx + mr + 2, mcy + mr + 2],
                     fill=(40, 16, 60, 255), outline=GOLD_D + (255,), width=2)
        lg = Image.open(f"{ROOT}/Assets/UI/Theme/{larva}").convert("RGBA")
        lg = lg.resize((int(mr * 1.74), int(mr * 1.74)), Image.LANCZOS)
        mask = Image.new("L", lg.size, 0)
        ImageDraw.Draw(mask).ellipse([0, 0, lg.width - 1, lg.height - 1], fill=255)
        base.paste(lg, (mcx - lg.width // 2, mcy - lg.height // 2),
                   Image.composite(lg.split()[-1], Image.new("L", lg.size, 0), mask))

        draw.text((cx + CW // 2, CARD_Y + 446 + lift), name, font=fb(31), fill=CREAM, anchor="mm")
        draw.text((cx + CW // 2, CARD_Y + 484 + lift), family, font=fr(22),
                  fill=(198, 180, 220), anchor="mm")

        bw = (CW - 60) // 2
        for j, (lbl, fill, edge) in enumerate([("IDLE", (40, 20, 60, 255), GOLD + (255,)),
                                               ("FLEX", (196, 150, 30, 255), (255, 226, 140, 255))]):
            bx = cx + 18 + j * (bw + 24)
            draw.rounded_rectangle([bx, CARD_Y + 524 + lift, bx + bw, CARD_Y + 590 + lift],
                                   radius=14, fill=fill, outline=edge, width=3)
            draw.text((bx + bw // 2, CARD_Y + 557 + lift), lbl, font=fb(24),
                      fill=(46, 26, 6) if j else CREAM, anchor="mm")

    for ax, ch in [(52, "<"), (W - 52, ">")]:
        draw.ellipse([ax - 26, 500, ax + 26, 558], fill=(20, 8, 32, 255),
                     outline=GOLD + (255,), width=3)
        draw.text((ax, 528), ch, font=fb(32), fill=GOLD, anchor="mm")

    for i in range(3):
        px = X0 + CW // 2 + i * STEP
        draw.ellipse([px - 9, H - NAV_H - 30, px + 9, H - NAV_H - 12],
                     fill=GOLD + (255,) if i == 0 else (88, 68, 108, 255))
    return base


def main():
    out = os.path.join(ROOT, "Docs", "Shop")
    os.makedirs(out, exist_ok=True)

    for name, fn in (("tab_buildings", build_buildings), ("tab_mutants", build_mutants)):
        base, draw = stage()
        fn(base, draw)
        path = os.path.join(out, f"{name}.png")
        base.convert("RGB").save(path)
        print(f"wrote {path}")

    a = Image.open(os.path.join(out, "tab_buildings.png"))
    b = Image.open(os.path.join(out, "tab_mutants.png"))
    sheet = Image.new("RGB", (W, a.height + b.height + 24), (8, 4, 14))
    sheet.paste(a, (0, 0))
    sheet.paste(b, (0, a.height + 24))
    sheet.save(os.path.join(out, "shop_concept.png"))
    print("wrote shop_concept.png")


if __name__ == "__main__":
    main()
