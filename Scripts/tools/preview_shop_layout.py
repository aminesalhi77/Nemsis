#!/usr/bin/env python3
"""Render shop layout mockups from the real art on disk.

Design-phase tool. Composites the authored 9-slice frame kit
(UI_Card_Frame, UI_Nav_Dock, UI_Btn_*) with real building art, real mutant
masters and the signature larva medallions, so the layout can be reviewed
before any Godot scene code is written.

    python Scripts/tools/preview_shop_layout.py

Geometry below is measured from the art files themselves (see FRAME_* and
DOCK_* constants) so content always lands inside the frames.
"""
import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
W, H = 1920, 1080
GOLD = (255, 206, 94)
GOLD_D = (170, 122, 32)
CREAM = (255, 241, 206)
PLUM = (42, 18, 54)

CONTENT_TOP = 100
TOP_BAR_H = 100

# Measured from UI_Card_Frame.png (708x1165): transparent-free interior rect.
FRAME_W, FRAME_H = 708, 1165
FRAME_INSET = (24, 59, 23, 27)          # left, top, right, bottom

# Measured from UI_Nav_Dock.png (2018x414): five slots, 213x192 each.
DOCK_ART_W, DOCK_ART_H = 2018, 414
DOCK_SLOT_CX = (258.5, 633.0, 1008.5, 1383.0, 1760.0)
DOCK_SLOT_CY = 251.5
DOCK_SLOT_W, DOCK_SLOT_H = 213, 192
DOCK_RENDER_W = 1320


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


def _tex(name):
    return Image.open(f"{ROOT}/Assets/UI/Theme/{name}").convert("RGBA")


def stage():
    """Backdrop cover-fitted to 1920x1080 with a light veil for contrast."""
    bd = _tex("Shop_Backdrop.png")
    scale = max(W / bd.width, H / bd.height)
    bd = bd.resize((int(bd.width * scale) + 1, int(bd.height * scale) + 1), Image.LANCZOS)
    x, y = (bd.width - W) // 2, (bd.height - H) // 2
    base = bd.crop((x, y, x + W, y + H)).convert("RGBA")
    draw = ImageDraw.Draw(base, "RGBA")
    draw.rectangle([0, 0, W, H], fill=(12, 5, 20, 74))
    return base, draw


def rr(draw, box, radius, fill=None, outline=None, width=2):
    draw.rounded_rectangle(box, radius=radius, fill=fill, outline=outline, width=width)


CATS = [
    ("BUILDINGS", "Icon_Cat_Buildings.png"),
    ("MUTANTS", "Icon_Cat_Mutants.png"),
    ("DECOR", "Icon_Cat_Decor.png"),
    ("ARMORY", "Icon_Cat_Armory.png"),
    ("BOOSTERS", "Icon_Cat_Boosters.png"),
]


# --------------------------------------------------------------------------- chrome

def top_bar(draw):
    draw.rectangle([0, 0, W, TOP_BAR_H], fill=(18, 8, 30, 238))
    draw.line([0, TOP_BAR_H, W, TOP_BAR_H], fill=GOLD_D + (255,), width=3)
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


def dock(base, draw, active_index):
    """Composite the authored dock plate and seat icons in its slots."""
    art = _tex("UI_Nav_Dock.png")
    dw = DOCK_RENDER_W
    dh = int(art.height * dw / art.width)
    dx = (W - dw) // 2
    dy = H - dh - 4
    base.alpha_composite(art.resize((dw, dh), Image.LANCZOS), (dx, dy))

    k = dw / DOCK_ART_W
    for i, (label, icon) in enumerate(CATS):
        cx = dx + DOCK_SLOT_CX[i] * k
        cy = dy + DOCK_SLOT_CY * k
        sw, sh = DOCK_SLOT_W * k, DOCK_SLOT_H * k
        on = i == active_index
        if on:
            rr(draw, [cx - sw / 2 + 3, cy - sh / 2 + 3, cx + sw / 2 - 3, cy + sh / 2 - 3],
               10, fill=(122, 30, 112, 235), outline=GOLD + (255,), width=3)
        ic = _tex(icon).resize((int(sh * 0.50), int(sh * 0.50)), Image.LANCZOS)
        base.alpha_composite(ic, (int(cx - ic.width / 2), int(cy - sh / 2 + sh * 0.10)))
        draw.text((cx, cy + sh * 0.30), label, font=fb(15) if on else fr(15),
                  fill=GOLD if on else (208, 194, 226), anchor="mm")


def header(draw, title, subtitle):
    draw.text((84, 146), title, font=fb(40), fill=CREAM, anchor="lm")
    draw.text((84, 182), subtitle, font=fr(21), fill=(200, 182, 222), anchor="lm")


# --------------------------------------------------------------------------- kit pieces

_BTN = {}


def button(base, draw, cx, y, w, h, text, kind="primary", gem=False, font_size=30):
    if kind not in _BTN:
        _BTN[kind] = _tex({"primary": "UI_Btn_Primary.png",
                           "upgrade": "UI_Btn_Upgrade.png",
                           "ghost": "UI_Btn_Ghost.png"}[kind])
    art = _BTN[kind]
    pad = 10
    base.alpha_composite(art.resize((int(w) + pad * 2, int(h) + pad * 2), Image.LANCZOS),
                         (int(cx - pad), int(y - pad)))
    tx = cx + w // 2
    if gem:
        gx = cx + 38
        gy = y + h // 2
        draw.polygon([(gx, gy - 17), (gx + 15, gy), (gx, gy + 17), (gx - 15, gy)],
                     fill=(120, 225, 255, 255), outline=(40, 120, 170, 255))
        tx += 16
    ink = (46, 26, 6) if kind != "ghost" else (206, 194, 220)
    draw.text((tx, y + h // 2), text, font=fb(font_size), fill=ink, anchor="mm")


def card(base, x, y, w, h):
    """Composite the authored card frame; return its usable interior rect."""
    art = _tex("UI_Card_Frame.png").resize((int(w), int(h)), Image.LANCZOS)
    base.alpha_composite(art, (x, y))
    kx, ky = w / FRAME_W, h / FRAME_H
    l, t, r, b = FRAME_INSET
    ix, iy = x + l * kx, y + t * ky
    iw, ih = w - (l + r) * kx, h - (t + b) * ky
    return ix, iy, iw, ih


def medallion(base, draw, cx, cy, r, larva):
    """Larva inside a crisp gold ring."""
    draw.ellipse([cx - r - 7, cy - r - 7, cx + r + 7, cy + r + 7], fill=(14, 6, 22, 255))
    draw.ellipse([cx - r - 7, cy - r - 7, cx + r + 7, cy + r + 7],
                 outline=(128, 92, 28, 255), width=6)
    draw.ellipse([cx - r - 7, cy - r - 7, cx + r + 7, cy + r + 7],
                 outline=GOLD + (255,), width=3)
    lg = _tex(larva)
    lg = lg.resize((int(r * 1.8), int(r * 1.8)), Image.LANCZOS)
    mask = Image.new("L", lg.size, 0)
    ImageDraw.Draw(mask).ellipse([0, 0, lg.width - 1, lg.height - 1], fill=255)
    base.paste(lg, (int(cx - lg.width / 2), int(cy - lg.height / 2)),
               Image.composite(lg.split()[-1], Image.new("L", lg.size, 0), mask))
    draw.ellipse([cx - r - 7, cy - r - 7, cx + r + 7, cy + r + 7],
                 outline=(255, 232, 170, 120), width=2)


CW, CH, CARD_Y, X0 = 396, 572, 200, 84
STEP = CW + 26


# --------------------------------------------------------------------------- screens

def build_buildings(base, draw):
    top_bar(draw)
    header(draw, "BUILDINGS", "Buy once — then tap it in the sanctuary to upgrade")

    items = [
        ("Gold Mine", "gold mine.png", "25 Gold / 5s", "2x2", "BUY", "150", True, False),
        ("Mana Well", "mana well.png", "20 Mana / 5s", "2x2", "BUY", "250", True, False),
        ("Blacksmith", "blacksmith.png", "War Forge  +10 Style", "2x2", "OWNED", "", True, True),
        ("Defense Tower", "defense tower.png", "Bastion  +10 Style", "1x1", "BUY", "250", False, False),
    ]
    for i, (name, art, desc, size, state, price, afford, owned) in enumerate(items):
        cx = X0 + i * STEP
        ix, iy, iw, ih = card(base, cx, CARD_Y, CW, CH)

        # art sits straight in the frame's interior
        im = Image.open(f"{ROOT}/Assets/Buildings/{art}").convert("RGBA")
        im.thumbnail((iw - 26, 300), Image.LANCZOS)
        base.alpha_composite(im, (int(ix + (iw - im.width) / 2), int(iy + 8 + (300 - im.height) / 2)))

        # footprint chip + level pips share one baseline row
        rr(draw, [ix + 8, iy + 300, ix + 106, iy + 338], 10,
           fill=(12, 6, 22, 240), outline=GOLD_D + (255,), width=2)
        draw.text((ix + 57, iy + 319), size, font=fb(20), fill=GOLD, anchor="mm")

        if owned:
            rr(draw, [ix + iw - 150, iy + 300, ix + iw - 8, iy + 338], 10,
               fill=(14, 44, 28, 240), outline=(126, 226, 156, 255), width=2)
            draw.text((ix + iw - 79, iy + 319), "Lv 2  ●●○", font=fb(19),
                      fill=(156, 240, 180), anchor="mm")

        draw.line([ix + 10, iy + 358, ix + iw - 10, iy + 358], fill=GOLD_D + (110,), width=2)
        draw.text((ix + iw / 2, iy + 392), name, font=fb(29), fill=CREAM, anchor="mm")
        draw.text((ix + iw / 2, iy + 424), desc, font=fr(20), fill=(196, 178, 218), anchor="mm")

        if owned:
            button(base, draw, ix + 16, iy + 452, iw - 32, 74, "UPGRADE  →  Lv 3", "upgrade", font_size=25)
        else:
            button(base, draw, ix + 16, iy + 452, iw - 32, 74, price,
                   "primary" if afford else "ghost", font_size=29)

    for ax, ch in [(46, "<"), (W - 46, ">")]:
        draw.ellipse([ax - 24, 486, ax + 24, 542], fill=(20, 8, 32, 245),
                     outline=GOLD + (255,), width=3)
        draw.text((ax, 512), ch, font=fb(30), fill=GOLD, anchor="mm")
    dock(base, draw, 0)
    return base


def build_mutants(base, draw):
    top_bar(draw)
    header(draw, "MUTANTS", "Art holds the still — the play badge previews idle and flex")

    mons = [
        ("Cheester", "Rare", (90, 200, 255), "Mechatron",
         "Mutants/Cheester/Cheester_Keyed.png", "Larva_Cheester.png"),
        ("Crystalline Sovereign", "Legendary", (255, 186, 70), "Prismatic",
         "Mutants/CrystallineSovereign/Sovereign_Keyed.png", "Larva_Sovereign.png"),
        ("Wolfskin Warden", "Epic", (196, 120, 255), "Beastkin",
         "Mutants/WolfskinWarden/WolfskinWarden_Keyed.png", "Larva_WolfskinWarden.png"),
    ]
    for i, (name, rarity, col, family, master, larva) in enumerate(mons):
        cx = X0 + i * STEP
        ix, iy, iw, ih = card(base, cx, CARD_Y, CW, CH)

        im = Image.open(f"{ROOT}/Assets/{master}").convert("RGBA")
        im.thumbnail((iw - 60, 296), Image.LANCZOS)
        base.alpha_composite(im, (int(ix + 8 + (iw - 60 - im.width) / 2), int(iy + 6 + (296 - im.height) / 2)))

        # play badge: opens the idle/flex preview
        bx, by = ix + 22, iy + 18
        draw.ellipse([bx, by, bx + 62, by + 62], fill=(12, 6, 20, 235), outline=GOLD + (255,), width=3)
        draw.polygon([(bx + 25, by + 18), (bx + 25, by + 44), (bx + 47, by + 31)], fill=GOLD + (255,))

        # rarity chip
        rr(draw, [ix + 8, iy + 274, ix + 150, iy + 312], 10,
           fill=(12, 6, 20, 240), outline=col + (255,), width=2)
        draw.text((ix + 79, iy + 293), rarity.upper(), font=fb(19), fill=col, anchor="mm")

        medallion(base, draw, ix + iw - 52, iy + 246, 44, larva)

        draw.line([ix + 10, iy + 332, ix + iw - 10, iy + 332], fill=GOLD_D + (110,), width=2)
        draw.text((ix + iw / 2, iy + 364), name, font=fb(26), fill=CREAM, anchor="mm")
        draw.text((ix + iw / 2, iy + 396), family, font=fr(20), fill=(198, 180, 220), anchor="mm")

        bw = int((iw - 36) / 2)
        button(base, draw, ix + 12, iy + 434, bw, 68, "IDLE", "ghost", font_size=21)
        button(base, draw, ix + 24 + bw, iy + 434, bw, 68, "FLEX", "primary", font_size=21)

    for ax, ch in [(46, "<"), (W - 46, ">")]:
        draw.ellipse([ax - 24, 486, ax + 24, 542], fill=(20, 8, 32, 245),
                     outline=GOLD + (255,), width=3)
        draw.text((ax, 512), ch, font=fb(30), fill=GOLD, anchor="mm")
    dock(base, draw, 1)
    return base


def main():
    out = os.path.join(ROOT, "Docs", "Shop")
    os.makedirs(out, exist_ok=True)
    for name, fn in (("tab_buildings", build_buildings), ("tab_mutants", build_mutants)):
        base, draw = stage()
        fn(base, draw)
        base.convert("RGB").save(os.path.join(out, f"{name}.png"))
        print(f"wrote {name}.png")

    a = Image.open(os.path.join(out, "tab_buildings.png"))
    b = Image.open(os.path.join(out, "tab_mutants.png"))
    sheet = Image.new("RGB", (W, a.height + b.height + 20), (8, 4, 14))
    sheet.paste(a, (0, 0))
    sheet.paste(b, (0, a.height + 20))
    sheet.save(os.path.join(out, "shop_concept.png"))
    print("wrote shop_concept.png")


if __name__ == "__main__":
    main()
