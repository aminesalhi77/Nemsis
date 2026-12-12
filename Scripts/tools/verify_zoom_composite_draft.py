#!/usr/bin/env python3
"""Checks draft data and one upscale sample, not visual seamlessness or Godot."""
from hashlib import sha256
import cv2
import numpy as np
from PIL import Image
from assemble_zoom_detail_draft import ASSETS, DRAFT, MODEL, PARTS, SOURCE, compose, feather_weights, upscale_overlapping
from verify_zoom_detail_trials import trials

source = np.asarray(Image.open(SOURCE).convert('RGB'))
parts = [np.asarray(Image.open(ASSETS / f'Zoom_{name}_Detail_Trial.png').convert('RGB')) for name, _ in PARTS]
composite = compose(source, parts)
w = feather_weights()
assert w.shape == (1024, 1024) and w[0, 500] == 0 and w[500, 500] == 1
assert np.array_equal(composite[0, 0], source[0, 0])
assert np.any(composite != source)
with Image.open(DRAFT) as result:
    assert result.size == (4096, 4096) and result.mode == 'RGB'
assert sha256(DRAFT.read_bytes()).hexdigest() == '25e245e458cf62b0588d9404e650b6360f507a62a48e9b6eabc4487a6cc33bf2'
# Compare block/halo SR to one whole 512px sample, not the full image.
sample = source[200:712, 100:612].copy()
model = cv2.dnn_superres.DnnSuperResImpl_create()
model.readModel(str(MODEL)); model.setModel('fsrcnn', 2)
whole = cv2.cvtColor(model.upsample(cv2.cvtColor(sample, cv2.COLOR_RGB2BGR)), cv2.COLOR_BGR2RGB)
tiled = upscale_overlapping(sample, model)
error = np.abs(tiled.astype(np.int16) - whole.astype(np.int16))
assert int(error.max()) <= 1
print('PASS: draft dimensions, source/hash checks and one halo-upscale sample (not visual seam proof)')
