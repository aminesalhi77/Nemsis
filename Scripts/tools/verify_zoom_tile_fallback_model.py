#!/usr/bin/env python3
"""Offline fallback policy model; does not execute or validate Godot code."""
import math


def needed_for_level(level, rect):
    left, top, right, bottom = rect
    scale = (4096 / (2**level)) / 2048
    x0, y0 = math.floor(left*scale/512), math.floor(top*scale/512)
    x1, y1 = math.ceil(right*scale/512), math.ceil(bottom*scale/512)
    return {(level, x, y) for y in range(y0, y1) for x in range(x0, x1)}


def choose(preferred, rect, cap, missing):
    attempted = []
    for level in range(preferred, 4):
        cells = needed_for_level(level, rect)
        if len(cells) > max(1, cap):
            continue
        attempted.append((level, len(cells)))
        if cells.isdisjoint(missing):
            return level, cells, attempted
    return -1, set(), attempted

full = (0, 0, 2048, 2048)
# 64 level-0 tiles exceed the budget; a complete 16-tile level is selected.
level, cells, attempts = choose(0, full, 48, set())
assert level == 1 and len(cells) == 16 and attempts == [(1, 16)]
# A missing tile in the preferred level forces a complete coarser level.
level, cells, attempts = choose(0, (0, 0, 500, 500), 48, {(0, 0, 0)})
assert level == 1 and len(cells) == 1 and len(attempts) == 2
# Missing data at every level does not claim a complete visible map.
level, cells, attempts = choose(0, (0, 0, 500, 500), 48, {(0, 0, 0), (1, 0, 0), (2, 0, 0), (3, 0, 0)})
assert level == -1 and not cells and len(attempts) == 4
print('PASS: model selects a complete budget-fitting LOD or reports failure (not Godot execution)')
