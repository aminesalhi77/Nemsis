#!/usr/bin/env python3
"""Offline invariants, not a visual or Godot rendering test."""
import cv2
import numpy as np
from PIL import Image
from defringe_zoom_composite import SOURCE, OUTPUT, EDGE_DISTANCE, clean

with Image.open(SOURCE) as im:
    source = np.asarray(im.convert('RGBA'))
with Image.open(OUTPUT) as im:
    actual = np.asarray(im.convert('RGBA'))
expected, visible, hidden = clean(source)
assert np.array_equal(actual, expected)
assert np.array_equal(source[:, :, 3], actual[:, :, 3])
assert np.array_equal(source[:, :, 0], actual[:, :, 0])
assert np.array_equal(source[:, :, 2], actual[:, :, 2])
assert np.all(actual[:, :, 1] <= source[:, :, 1])
distance = cv2.distanceTransform((source[:, :, 3] > 0).astype(np.uint8), cv2.DIST_L2, 3)
interior = (source[:, :, 3] > 0) & (distance > EDGE_DISTANCE)
assert np.array_equal(source[interior], actual[interior])
assert visible and hidden
print(f'PASS: {visible} visible and {hidden} hidden colors adjusted; alpha and interior unchanged')
