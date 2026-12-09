#!/usr/bin/env python3
"""Measure the gold rim of a generated 9-slice UI asset and sanity-check its insets.

`StyleBoxTexture` insets are in TEXTURE pixels. Two things break if they are wrong:

  * inset < drawn rim  -> the gold border gets stretched into the texture's middle
  * inset > half the on-screen size -> the stretchable middle collapses

This script measures the rim straight out of the PNG (walking inward from the
centre of each edge until the warm-gold border gives way to the flat interior) and
then checks the constants in UIManager.gd against the size each asset is actually
drawn at.

Usage:
  python Scripts/tools/measure_ui_rims.py            # report + verify
  python Scripts/tools/measure_ui_rims.py --verbose  # per-pixel edge profiles
"""
from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
THEME = ROOT / "Assets" / "UI" / "Theme"

# asset -> (usage width, usage height, inset constant names in UIManager.gd, runtime scaled height or 0)
ASSETS = {
    "UI_TopBar_BG.png":        (1260, 58,  ("INSET_TOPBAR_X", "INSET_TOPBAR_Y"), 0),
    "UI_BottomNav_BG.png":     (1075, 70,  ("INSET_NAV_X", "INSET_NAV_Y"), 0),
    "UI_Button_Strike.png":    (226, 54,   ("INSET_ACTION_X", "INSET_ACTION_Y"), 64),
    "UI_Button_Special.png":   (226, 54,   ("INSET_ACTION_X", "INSET_ACTION_Y"), 64),
    "UI_Button_Clean.png":     (190, 46,   ("INSET_BTN_X", "INSET_BTN_Y"), 56),
    "UI_Panel_Side.png":       (196, 74,   ("INSET_CARD_X", "INSET_CARD_Y"), 0),
    "UI_Portrait_Frame.png":   (52, 52,    ("INSET_PORTRAIT", "INSET_PORTRAIT"), 0),
}


def _is_gold(px) -> bool:
    r, g, b, a = (int(v) for v in px)
    return a > 40 and r > 100 and (r - b) > 45


def rim_thickness(arr: np.ndarray, axis: str) -> int:
    """Pixels from the opaque edge inward until the interior becomes flat.

    Solid-gold buttons fool a naive "until the gold ends" test, because their fill
    *is* gold. Instead we walk in from the edge and stop at the first run of six
    near-identical pixels, which is where the border stops modulating and the flat
    interior begins.
    """
    h, w = arr.shape[:2]
    seq = arr[:, w // 2] if axis == "y" else arr[h // 2, :]

    # skip the transparent margin
    i = 0
    while i < len(seq) and seq[i][3] < 20:
        i += 1

    run = 0
    limit = min(len(seq) - 1, i + 90)
    for j in range(i, limit):
        p, q = seq[j], seq[j + 1]
        if (abs(int(p[0]) - int(q[0])) < 12
                and abs(int(p[1]) - int(q[1])) < 12
                and abs(int(p[2]) - int(q[2])) < 12):
            run += 1
            if run >= 6:
                return (j - run + 1) - i
        else:
            run = 0
    return limit - i


def load_constants() -> dict[str, float]:
    src = (ROOT / "UIManager.gd").read_text(encoding="utf-8")
    return {
        m.group(1): float(m.group(2))
        for m in re.finditer(r"^const (INSET_\w+): float = ([\d.]+)", src, re.M)
    }


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--verbose", action="store_true")
    args = ap.parse_args()

    consts = load_constants()
    failures = 0
    print(f"{'asset':24s} {'texture':>10s} {'used':>9s} {'rim x/y':>9s} "
          f"{'inset x/y':>10s} {'stretch':>11s}  status")
    print("-" * 92)

    for name, (use_w, use_h, (cx_name, cy_name), scaled_h) in ASSETS.items():
        path = THEME / name
        if not path.exists():
            print(f"{name:24s} MISSING")
            failures += 1
            continue

        pil_img = Image.open(path).convert("RGBA")
        if scaled_h > 0 and pil_img.height > scaled_h:
            scaled_w = max(1, int(round(pil_img.width * scaled_h / pil_img.height)))
            pil_img = pil_img.resize((scaled_w, scaled_h), Image.Resampling.LANCZOS)
        arr = np.asarray(pil_img).astype(np.uint8)
        tex_h, tex_w = arr.shape[:2]
        rim_x = rim_thickness(arr, "x")
        rim_y = rim_thickness(arr, "y")

        inset_x = consts.get(cx_name, 0.0)
        inset_y = consts.get(cy_name, 0.0)
        stretch_w = use_w - 2 * inset_x
        stretch_h = use_h - 2 * inset_y

        problems = []
        # The inset must at least cover the painted rim, or it eats the border.
        if inset_x + 1 < rim_x:
            problems.append(f"inset_x {inset_x:.0f} < rim {rim_x}")
        if inset_y + 1 < rim_y:
            problems.append(f"inset_y {inset_y:.0f} < rim {rim_y}")
        # The middle must survive.
        if stretch_w <= 0:
            problems.append(f"width collapses ({stretch_w:.0f})")
        if stretch_h <= 0:
            problems.append(f"height collapses ({stretch_h:.0f})")

        status = "ok" if not problems else "FAIL: " + "; ".join(problems)
        if problems:
            failures += 1
        print(f"{name:24s} {tex_w:>4d}x{tex_h:<5d} {use_w:>4d}x{use_h:<4d} "
              f"{rim_x:>3d}/{rim_y:<5d} {inset_x:>4.0f}/{inset_y:<5.0f} "
              f"{stretch_w:>4.0f}x{stretch_h:<6.0f}  {status}")

        if args.verbose:
            print(f"    {cx_name}={inset_x}  {cy_name}={inset_y}")

    print("-" * 92)
    if failures:
        print(f"{failures} asset(s) need attention")
        return 1
    print("all 9-slice insets match their assets")
    return 0


if __name__ == "__main__":
    sys.exit(main())
