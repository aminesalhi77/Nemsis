#!/usr/bin/env python3
"""Author runtime motion and smooth, overlapping anatomical masks from PR31 art.

Does not recut or overwrite the verified master/Parts/manifest. Requires Pillow
and numpy. Source pixels are retained, but runtime boundaries deliberately
replace watershed puzzle cuts. This is not hand-painted hidden limb artwork.
"""
from pathlib import Path
import json
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from write_texture_import import write_import

ROOT = Path(__file__).resolve().parents[2]
BASE = ROOT / "Assets/Mutants/Cheester"


def b(angle=0, move=None, scale=None):
    out = {"angle": angle}
    if move is not None:
        out["move"] = move
    if scale is not None:
        out["scale"] = scale
    return out


def pose(frame, **bones):
    return {"frame": frame, "bones": bones}


def motion(frames, poses, fps=24, loop=False, impact=None):
    out = {"frames": frames, "fps": fps, "loop": loop, "poses": poses}
    if impact is not None:
        out["impact"] = impact
    return out


def main():
    # Repivot the head at its lower seam and shoulders near the torso socket.
    # Original joints were segmentation seeds, not anatomical rotation centers.
    data = {
        "version": 1,
        "core_glow": {"bone": "torso", "point_in_master": [1340, 650], "radius": 32},
        "blink_eyes": [[285, 239, 35, 32], [453, 238, 31, 31]],
        "overlap_padding": 0,
        "joint_overrides": {
            "head": [1311, 435],
            "shoulder_l": [985, 415], "shoulder_r": [1639, 415],
            "upper_arm_l": [825, 510], "upper_arm_r": [1799, 510],
            "forearm_l": [635, 675], "forearm_r": [1989, 675],
            "fist_l": [360, 925], "fist_r": [2264, 925],
            "cape": [935, 665],
        },
        "animations": {
            "idle": motion(36, [
                pose(0),
                pose(9, torso=b(-0.25, [0, -8], [1.008, 1.009]), head=b(0.6),
                     shoulder_l=b(0.5), shoulder_r=b(-0.6), forearm_l=b(-0.5), cape=b(1.8)),
                pose(18, torso=b(0.15, [0, -15], [1.012, 1.012]), head=b(-0.5),
                     shoulder_l=b(0.9), shoulder_r=b(-0.9), forearm_r=b(0.6), cape=b(-0.6)),
                pose(27, torso=b(0.2, [0, -6], [1.005, 1.006]), head=b(-0.4),
                     shoulder_l=b(0.3), shoulder_r=b(-0.3), cape=b(-1.5)),
                pose(36),
            ], fps=12, loop=True),
            "attack": motion(16, [
                pose(0),
                pose(3, torso=b(-2, [-24, 12], [1.015, 0.985]), head=b(2.5),
                     shoulder_r=b(7), upper_arm_r=b(10), forearm_r=b(16), fist_r=b(-8),
                     forearm_l=b(-15), cape=b(4)),
                pose(5, torso=b(-2.5, [-36, 15]), head=b(3), shoulder_r=b(9),
                     upper_arm_r=b(12), forearm_r=b(20), fist_r=b(-12), forearm_l=b(-20), cape=b(6)),
                pose(8, root=b(0, [34, 0]), torso=b(2.5, [18, -10], [1.025, 1.005]),
                     head=b(-3), shoulder_r=b(-12), upper_arm_r=b(-22), forearm_r=b(-30),
                     fist_r=b(15, [15, 0], [1.055, 1.055]), shoulder_l=b(-3), forearm_l=b(-28), cape=b(-9)),
                pose(9, root=b(0, [38, 0]), torso=b(2, [15, -8]), head=b(-1),
                     shoulder_r=b(-10), upper_arm_r=b(-20), forearm_r=b(-27), fist_r=b(12),
                     forearm_l=b(-23), cape=b(-12)),
                pose(12, torso=b(0.6, [4, 4]), head=b(1), shoulder_r=b(-3),
                     upper_arm_r=b(-6), forearm_r=b(-8), fist_r=b(4), cape=b(7)),
                pose(16),
            ], impact=8),
            "hurt": motion(10, [
                pose(0),
                pose(2, root=b(0, [-18, 0]), torso=b(-3.8, [-24, 15], [1.0, 0.97]),
                     head=b(-6), shoulder_l=b(4), shoulder_r=b(4), forearm_l=b(8), forearm_r=b(8), cape=b(9)),
                pose(4, root=b(0, [-10, 0]), torso=b(-2, [-10, 8]), head=b(-3), cape=b(-6)),
                pose(7, torso=b(0.8, [5, -5]), head=b(1.8), cape=b(3)),
                pose(10),
            ]),
            "defeat": motion(60, [
                pose(0),
                # Pain recoil, a failed attempt to brace, then knees buckle.
                pose(3, root=b(-2, [-15, 0]), torso=b(-4, [-22, 18], [1, 0.98]),
                     head=b(-9), shoulder_l=b(3), shoulder_r=b(-3),
                     forearm_l=b(-16), forearm_r=b(16), cape=b(5)),
                pose(7, torso=b(3, [12, 28], [1.01, 0.97]), head=b(7),
                     shoulder_l=b(-2), shoulder_r=b(2), forearm_l=b(-25), forearm_r=b(25), cape=b(-5)),
                pose(12, root=b(3, [-20, 0]), torso=b(-4, [-15, 36], [1.01, 0.97]), head=b(-8),
                     upper_arm_l=b(-3), upper_arm_r=b(3), forearm_l=b(-30), forearm_r=b(30), cape=b(5)),
                pose(19, root=b(5, [-28, 0]), hip=b(0, [0, 25]), torso=b(5, [15, 48], [1, 0.96]),
                     head=b(10), upper_arm_l=b(-4), upper_arm_r=b(4), forearm_l=b(-28), forearm_r=b(28), cape=b(7)),
                pose(25, root=b(4, [-35, 0]), hip=b(0, [0, 20]), torso=b(5, [12, 60], [1, 0.95]),
                     head=b(8), shoulder_l=b(4), shoulder_r=b(-4), forearm_l=b(-22), forearm_r=b(22), cape=b(-4)),
                pose(30, root=b(5, [-40, 0]), hip=b(0, [0, 24]), torso=b(6, [8, 72], [1, 0.95]),
                     head=b(9), shoulder_l=b(5), shoulder_r=b(-5), upper_arm_l=b(-3), upper_arm_r=b(3),
                     forearm_l=b(-18), forearm_r=b(18), cape=b(-7)),
                # Body bones stop here; independent art fragments do the rest.
                pose(60, root=b(5, [-40, 0]), hip=b(0, [0, 24]), torso=b(6, [8, 72], [1, 0.95]),
                     head=b(9), shoulder_l=b(5), shoulder_r=b(-5), upper_arm_l=b(-3), upper_arm_r=b(3),
                     forearm_l=b(-18), forearm_r=b(18), cape=b(-7)),
            ]),
            "flex": motion(48, [
                pose(0),
                pose(7, torso=b(0, [0, 12], [1.02, 0.98]), head=b(2),
                     shoulder_l=b(-2), shoulder_r=b(2), cape=b(4)),
                pose(17, torso=b(0, [0, -18], [1.035, 1.015]), head=b(-2),
                     shoulder_l=b(6), shoulder_r=b(-6), upper_arm_l=b(12), upper_arm_r=b(-12),
                     forearm_l=b(55), forearm_r=b(-55), fist_l=b(-12), fist_r=b(12), cape=b(-6)),
                pose(25, torso=b(-0.7, [0, -23], [1.04, 1.02]), head=b(2.5),
                     shoulder_l=b(7), shoulder_r=b(-7), upper_arm_l=b(14), upper_arm_r=b(-14),
                     forearm_l=b(60), forearm_r=b(-60), fist_l=b(-15), fist_r=b(15), cape=b(3)),
                pose(33, torso=b(0.6, [0, -16], [1.03, 1.01]), head=b(-2),
                     shoulder_l=b(6), shoulder_r=b(-6), upper_arm_l=b(12), upper_arm_r=b(-12),
                     forearm_l=b(55), forearm_r=b(-55), fist_l=b(-12), fist_r=b(12), cape=b(-3)),
                pose(42, torso=b(0, [0, 6]), head=b(1), forearm_l=b(8), forearm_r=b(-8), cape=b(5)),
                pose(48),
            ]),
        },
    }
    data["animations"]["defeat"]["breakup"] = {
        "frame": 30, "seed": 8327, "spread_limit": 0.14, "pile": True,
    }
    manifest = json.loads((BASE / "Cheester_Rig.json").read_text())
    # Author planted ankle keys through the connected leg chain. Small knee
    # bends/boot compensation keep the failed brace from sinking through floor.
    joints = {"root": np.array([1312.0, 1536.0])}
    joints.update({name: np.array(data["joint_overrides"].get(name, part["joint_in_master"]), dtype=float)
                   for name, part in manifest["parts"].items()})
    for key in data["animations"]["defeat"]["poses"]:
        channels = key["bones"]
        bend = min(6.0, max(0, key["frame"] - 12) / 3.0)
        for side, sign in [("l", -1), ("r", 1)]:
            channels["thigh_" + side] = b(sign * bend)
            channels["shin_" + side] = b(-sign * bend * 2)
            parent = np.eye(3)
            parent_angle = 0.0
            for name in ["root", "hip", "thigh_" + side, "shin_" + side]:
                bone_parent = manifest["parts"][name]["parent"] if name != "root" else None
                delta = joints[name] - joints[bone_parent] if bone_parent else np.zeros(2)
                channel = channels.get(name, {})
                parent_angle += channel.get("angle", 0)
                angle = np.deg2rad(channel.get("angle", 0))
                delta = delta + np.array(channel.get("move", [0, 0]))
                local = np.array([[np.cos(angle), -np.sin(angle), delta[0]],
                                  [np.sin(angle), np.cos(angle), delta[1]], [0, 0, 1.]])
                parent = parent @ local
            boot = "boot_" + side
            target = np.append(joints[boot] - joints["root"], 1)
            ankle = (np.linalg.inv(parent) @ target)[:2]
            rest = joints[boot] - joints["shin_" + side]
            channels[boot] = b(-parent_angle, [round(float(v), 8) for v in ankle - rest])
    if "--defeat-only" in sys.argv:
        motion_path = BASE / "Cheester_Motion.json"
        existing = json.loads(motion_path.read_text())
        existing["animations"]["defeat"] = data["animations"]["defeat"]
        motion_path.write_text(json.dumps(existing, indent=2) + "\n")
        print("Updated defeat only; attack, approved art and other motions unchanged.")
        return
    manifest = json.loads((BASE / "Cheester_Rig.json").read_text())
    master = Image.open(BASE / manifest["master"]).convert("RGBA")
    # Smooth, anatomical masks replace the watershed's jigsaw-like runtime
    # boundaries. They deliberately overlap. Source Parts stay unchanged.
    polygons = {
        "head": [(995, 0), (1645, 0), (1655, 200), (1578, 230), (1595, 410), (1540, 462), (1100, 462), (1065, 410), (1080, 235), (990, 205)],
        "torso": [(960, 230), (1120, 220), (1120, 430), (1515, 430), (1510, 220), (1685, 230), (1750, 450), (1725, 815), (1640, 965), (1430, 1015), (1100, 1015), (980, 950), (900, 810), (900, 480)],
        "hip": [(1070, 925), (1545, 925), (1600, 1100), (1430, 1260), (1280, 1310), (1150, 1230), (1050, 1110)],
        "cape": [(910, 570), (1025, 650), (1050, 1150), (790, 1210), (640, 1150), (665, 1010), (760, 830)],
        "shoulder_l": [(590, 350), (875, 145), (940, 155), (1030, 465), (825, 565), (710, 490)],
        "upper_arm_l": [(655, 440), (900, 465), (935, 520), (880, 625), (705, 740), (575, 640)],
        "forearm_l": [(395, 555), (545, 555), (690, 680), (680, 845), (490, 995), (145, 875), (155, 760), (285, 645)],
        "fist_l": [(145, 820), (325, 850), (455, 935), (495, 1090), (460, 1265), (85, 1265), (0, 1120), (0, 990)],
        "thigh_l": [(1020, 960), (1170, 960), (1260, 1090), (1235, 1245), (1100, 1300), (950, 1260), (950, 1120)],
        "shin_l": [(945, 1210), (1180, 1210), (1230, 1365), (1180, 1440), (920, 1440)],
        "boot_l": [(900, 1340), (1170, 1340), (1220, 1440), (1220, 1536), (845, 1536), (845, 1455)],
    }
    for name in ["shoulder", "upper_arm", "forearm", "fist", "thigh", "shin", "boot"]:
        polygons[name + "_r"] = [(2624 - x, y) for x, y in polygons[name + "_l"]]
    target = BASE / "Overlap"
    target.mkdir(exist_ok=True)
    data["runtime_parts"] = {}
    masks = {}
    for name, info in manifest["parts"].items():
        mask = Image.new("L", master.size)
        draw = ImageDraw.Draw(mask)
        draw.polygon(polygons[name], fill=255)
        if name == "hip":
            # Keep the tail attached to the pelvis, not to a moving shin.
            draw.polygon([(715, 1165), (900, 1255), (1120, 1250), (1270, 1240), (1190, 1365), (905, 1400), (765, 1330)], fill=255)
        masks[name] = np.array(mask.filter(ImageFilter.GaussianBlur(0.55)))
    # Restore silhouette extremities missed by a polygon (finger tips, horn
    # rims, torn cape edges) using their original verified ownership only where
    # no anatomical mask already covers them. Avoids a new neutral-pose hole.
    covered = np.maximum.reduce(list(masks.values()))
    for name, info in manifest["parts"].items():
        original_mask = Image.new("L", master.size)
        source = Image.open(BASE / info["image"]).convert("RGBA")
        origin = tuple(info["joint_in_master"][i] - info["pivot"][i] for i in range(2))
        original_mask.paste(source.getchannel("A"), origin)
        masks[name] = np.maximum(masks[name], np.where(covered < 240, np.array(original_mask), 0).astype(np.uint8))
        mask = Image.fromarray(masks[name])
        image = master.copy()
        alpha = np.minimum(np.array(image)[:, :, 3], np.array(mask))
        image.putalpha(Image.fromarray(alpha))
        bounds = image.getbbox()
        assert bounds, name
        image = image.crop(bounds)
        path = target / Path(info["image"]).name
        image.save(path)
        write_import(str(path.relative_to(ROOT)))
        data["runtime_parts"][name] = {
            "image": "Overlap/" + path.name,
            "origin": list(bounds[:2]),
            "size": list(image.size),
            "z": 55 if name.startswith("shoulder") else info["z"],
        }
    data["overlap_padding"] = 0
    (BASE / "Cheester_Motion.json").write_text(json.dumps(data, indent=2) + "\n")
    print("Authored five motions + 18 smooth overlapping runtime parts. Original verified rig unchanged.")


if __name__ == "__main__":
    main()
