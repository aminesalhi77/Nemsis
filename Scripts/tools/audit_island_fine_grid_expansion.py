#!/usr/bin/env python3
"""Sample candidate extra grass; no save, gameplay or art changes."""
from hashlib import sha256
import json
import re
import numpy as np
import cv2
from PIL import Image
from prototype_zoom_tiles import reduce_alpha_correct
from build_zoom_alignment_review import ART, LAYOUT, OUTPUT, PATTERN, MATRIX


def main():
    review = json.loads(OUTPUT.read_text())
    assert review['layout_sha256'] == sha256(LAYOUT.read_bytes()).hexdigest()
    assert review['art_sha256'] == sha256(ART.read_bytes()).hexdigest()
    assert review['matrix'] == MATRIX
    image = reduce_alpha_correct(np.asarray(Image.open(ART).convert('RGBA')))
    matrix = np.asarray(MATRIX)
    projected_regions = []
    for row in re.findall(PATTERN, LAYOUT.read_text()):
        ident = row[0]
        ox, oy, ax, ay, bx, by = map(float, row[3:9])
        width, height = map(int, row[-2:])
        good = tested = low_alpha = 0
        corners = []
        for x, y in ((-1, -1), (width + 1, -1), (width + 1, height + 1), (-1, height + 1)):
            corners.append([ox + ax*x + bx*y, oy + ay*x + by*y])
        projected_regions.append((ident, np.asarray(corners, dtype=np.float32)))
        # One old-cell margin: this is a bounded exploration, not a layout.
        for x in range(-2, width * 2 + 2):
            for y in range(-2, height * 2 + 2):
                if 0 <= x < width * 2 and 0 <= y < height * 2:
                    continue
                tested += 1
                all_grass = True
                has_low_alpha = False
                for u in (0, .25, .5, .75, 1):
                    for v in (0, .25, .5, .75, 1):
                        point = np.array([ox + ax*(x+u)*.5 + bx*(y+v)*.5,
                                          oy + ay*(x+u)*.5 + by*(y+v)*.5, 1])
                        px, py = np.rint(matrix @ point).astype(int)
                        if not (0 <= px < 2048 and 0 <= py < 2048):
                            has_low_alpha = True
                            all_grass = False
                            continue
                        red, green, blue, alpha = map(int, image[py, px])
                        has_low_alpha |= alpha < 250
                        all_grass &= alpha >= 250 and green > red * 1.07 and green > blue * 1.2
                good += all_grass
                low_alpha += has_low_alpha
        print(f'{ident}: {good}/{tested} extra fine cells passed every color sample; {low_alpha} have low-alpha/out-of-bounds samples')
    for i, (name, polygon) in enumerate(projected_regions):
        for other, other_polygon in projected_regions[i+1:]:
            area, _ = cv2.intersectConvexConvex(polygon, other_polygon)
            print(f'{name} / {other}: expanded rectangle intersection area {area:.2f} old-art pixels squared')
    print('Exploration only: counts are NOT safe land, approved placement, capacity, collision, or a live grid.')


if __name__ == '__main__':
    main()
