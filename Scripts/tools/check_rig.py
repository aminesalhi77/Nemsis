#!/usr/bin/env python3
"""Verify a rigged mutant's part set tiles its master image.

A rig lives or dies on one property: reassembling every part at its pivot must
reproduce the original silhouette. If a part is missing, mis-cropped or has a
wrong pivot, the character shows a hole or a doubled limb the moment a joint
rotates -- and that is invisible by reading the manifest.

Checks:
  * every part named in the manifest exists, with an .import sidecar
  * pivots lie inside their own part
  * reassembly covers the master silhouette (IoU + uncovered-pixel ratio)
  * parent bones exist and the tree is acyclic

Usage:
  python Scripts/tools/check_rig.py [Assets/Mutants/Cheester/Cheester_Rig.json]
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
DEFAULT = ROOT / "Assets" / "Mutants" / "Cheester" / "Cheester_Rig.json"

MIN_IOU = 0.95
MAX_UNCOVERED = 0.02


def main() -> int:
    rig_path = Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT
    if not rig_path.exists():
        print(f"missing {rig_path}", file=sys.stderr)
        return 1
    base = rig_path.parent
    man = json.loads(rig_path.read_text(encoding="utf-8"))
    w, h = man["master_size"]
    parts = man["parts"]

    failures = 0

    def check(ok: bool, label: str, detail: str = "") -> None:
        nonlocal failures
        print(("  ok    " if ok else "  FAIL  ") + label + (f"  [{detail}]" if detail and not ok else ""))
        if not ok:
            failures += 1

    print(f"\n{man.get('name', rig_path.stem)} rig @ {w}x{h}, {len(parts)} parts")

    print("\nParts")
    for name, info in sorted(parts.items()):
        p = base / info["image"]
        exists = p.exists()
        check(exists, f"{name}: image present")
        check((base / (info["image"] + ".import")).exists(), f"{name}: .import sidecar")
        if not exists:
            continue
        im = Image.open(p)
        pw, ph = im.size
        px, py = info["pivot"]
        check(0 <= px <= pw and 0 <= py <= ph,
              f"{name}: pivot inside part", f"pivot {px},{py} vs {pw}x{ph}")
        check(pw > 4 and ph > 4, f"{name}: part is not empty", f"{pw}x{ph}")

    print("\nHierarchy")
    names = set(parts)
    for name, info in sorted(parts.items()):
        parent = info.get("parent")
        check(parent in names or parent in ("root",), f"{name}: parent '{parent}' resolves")
    # cycle detection
    for name in names:
        seen, cur = set(), name
        ok = True
        while cur in names:
            if cur in seen:
                ok = False
                break
            seen.add(cur)
            cur = parts[cur].get("parent", "root")
        check(ok, f"{name}: no parent cycle")

    print("\nReassembly")
    canvas = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for name, info in sorted(parts.items(), key=lambda kv: kv[1].get("z", 0)):
        im = Image.open(base / info["image"]).convert("RGBA")
        jx, jy = info["joint_in_master"]
        px, py = info["pivot"]
        canvas.alpha_composite(im, (jx - px, jy - py))

    master_path = base / man["master"]
    master = Image.open(master_path).convert("RGBA")
    a = np.asarray(canvas)[:, :, 3] > 128
    b = np.asarray(master)[:, :, 3] > 128
    inter, union = (a & b).sum(), (a | b).sum()
    iou = float(inter) / max(1, union)
    uncovered = float((b & ~a).sum()) / max(1, b.sum())

    check(iou >= MIN_IOU, "parts tile the master silhouette", f"IoU {iou:.4f} < {MIN_IOU}")
    check(uncovered <= MAX_UNCOVERED, "no master pixel is left uncovered",
          f"{100 * uncovered:.2f}% uncovered")
    print(f"        IoU {iou:.4f}, uncovered {100 * uncovered:.2f}%")

    print("\n" + "-" * 56)
    if failures:
        print(f"{failures} check(s) failed")
        return 1
    print("rig verified")
    return 0


if __name__ == "__main__":
    sys.exit(main())
