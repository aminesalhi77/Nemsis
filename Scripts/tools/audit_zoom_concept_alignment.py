#!/usr/bin/env python3
"""Offline alignment evidence only: never changes map, cells or saves."""
from pathlib import Path
import re
import cv2
import numpy as np
from PIL import Image
from prototype_zoom_tiles import reduce_alpha_correct

ROOT = Path(__file__).resolve().parents[2]
OLD = ROOT / 'Assets/Environment/FloatingIslands/Islands_Uncropped_Candidate.png'
NEW = ROOT / 'Assets/Environment/Source/FloatingIslands/Zoom_Composite_2x_Alpha_Draft.png'
LAYOUT = ROOT / 'Scripts/World/FloatingIslandLayout.gd'


def gray(rgba: np.ndarray) -> np.ndarray:
    alpha = rgba[:, :, 3:4].astype(np.float32) / 255
    color = rgba[:, :, :3].astype(np.float32) * alpha + 48 * (1 - alpha)
    return cv2.cvtColor(color.astype(np.uint8), cv2.COLOR_RGB2GRAY)


def main() -> None:
    old = np.asarray(Image.open(OLD).convert('RGBA'))
    new = reduce_alpha_correct(np.asarray(Image.open(NEW).convert('RGBA')))
    sift = cv2.SIFT_create(nfeatures=10000)
    key_a, desc_a = sift.detectAndCompute(gray(old), None)
    key_b, desc_b = sift.detectAndCompute(gray(new), None)
    assert desc_a is not None and desc_b is not None
    pairs = cv2.BFMatcher().knnMatch(desc_a, desc_b, k=2)
    matches = [a for a, b in pairs if a.distance < 0.7 * b.distance]
    assert len(matches) >= 10
    a = np.float32([key_a[m.queryIdx].pt for m in matches])
    b = np.float32([key_b[m.trainIdx].pt for m in matches])
    cv2.setRNGSeed(0)
    matrix, flags = cv2.estimateAffine2D(a, b, method=cv2.RANSAC, ransacReprojThreshold=4)
    assert matrix is not None and flags is not None
    mask = flags.ravel().astype(bool)
    error = np.linalg.norm(a @ matrix[:, :2].T + matrix[:, 2] - b, axis=1)
    print('candidate affine (old art -> concept 2048px):', np.round(matrix, 4).tolist())
    print('matches:', len(matches), 'inliers:', int(mask.sum()), 'inlier error p50/p95:', np.round(np.percentile(error[mask], [50, 95]), 2).tolist())
    # Test sampled terrain only; hue checks are a rough proxy, not a mask.
    pattern = r'\{"id": "([^"]+)", "global_origin": Vector2i\((-?\d+), (-?\d+)\), "origin": Vector2\(([\d.]+), ([\d.]+)\), "axis_x": Vector2\(([\d.-]+), ([\d.-]+)\), "axis_y": Vector2\(([\d.-]+), ([\d.-]+)\), "size": Vector2i\((\d+), (\d+)\)\}'
    grids = re.findall(pattern, LAYOUT.read_text())
    assert len(grids) == 3
    for ident, _, _, ox, oy, ax, ay, bx, by, nx, ny in grids:
        ox, oy, ax, ay, bx, by = map(float, (ox, oy, ax, ay, bx, by))
        samples = fail = outside = 0
        bad_cells = set()
        for x in range(int(nx)):
            for y in range(int(ny)):
                for u in (.1, .3, .5, .7, .9):
                    for v in (.1, .3, .5, .7, .9):
                        point = np.array([ox + ax * (x + u) + bx * (y + v), oy + ay * (x + u) + by * (y + v), 1])
                        xx, yy = np.rint(matrix @ point).astype(int)
                        samples += 1
                        if not (0 <= xx < new.shape[1] and 0 <= yy < new.shape[0]):
                            outside += 1; bad_cells.add((x, y)); continue
                        r, g, blue, alpha = map(int, new[yy, xx])
                        if not (g > r * 1.07 and g > blue * 1.2 and alpha >= 250):
                            fail += 1; bad_cells.add((x, y))
        print(ident, 'cells', int(nx)*int(ny), 'samples', samples, 'non-grass/low-alpha', fail, 'outside', outside, 'affected cells', len(bad_cells))
    portal = matrix @ np.array([949.0, 111.0, 1.0])
    print('proposed portal center (concept 2048px):', np.round(portal, 2).tolist())
    print('RESULT: diagnostic only; this does not approve alignment or create a migration.')


if __name__ == '__main__':
    main()
