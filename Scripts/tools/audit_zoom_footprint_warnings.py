#!/usr/bin/env python3
"""Count candidate warning-cell overlaps, not valid placements or capacity."""
from hashlib import sha256
import json
import re
from build_zoom_alignment_review import ART, LAYOUT, OUTPUT, PATTERN


def count_anchors(width, height, size, warnings):
    total = overlap = 0
    for x in range(max(0, width - size + 1)):
        for y in range(max(0, height - size + 1)):
            cells = {(x + dx, y + dy) for dx in range(size) for dy in range(size)}
            total += 1
            overlap += bool(cells & warnings)
    return total, overlap


def main():
    data = json.loads(OUTPUT.read_text())
    assert data['layout_sha256'] == sha256(LAYOUT.read_bytes()).hexdigest(), 'stale layout'
    assert data['art_sha256'] == sha256(ART.read_bytes()).hexdigest(), 'stale candidate art'
    rows = re.findall(PATTERN, LAYOUT.read_text())
    assert len(rows) == 3
    assert count_anchors(3, 3, 2, {(1, 1)}) == (4, 4)
    assert count_anchors(3, 3, 2, set()) == (4, 0)
    assert count_anchors(2, 2, 3, set()) == (0, 0)
    for row in rows:
        ident, width, height = row[0], int(row[-2]), int(row[-1])
        warnings = {tuple(cell) for cell in data['flagged'][ident]}
        assert all(0 <= x < width and 0 <= y < height for x, y in warnings)
        print(ident, ', '.join(f'{size}x{size}: {bad}/{total}' for size in range(1, 5)
                               for total, bad in [count_anchors(width, height, size, warnings)]))
    print('Counts: warning-overlapping anchors / in-bounds anchors; no occupancy or placement validation.')


if __name__ == '__main__':
    main()
