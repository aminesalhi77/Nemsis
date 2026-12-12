#!/usr/bin/env python3
"""Offline x2 super-resolution for the isolated island-art candidate.

Requires Pillow, NumPy and opencv-contrib-python-headless. Uses the vendored
Apache-2.0 FSRCNN model; original artwork and alpha are preserved separately.
This does not modify or activate any world or save.
"""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image
from prepare_floating_island_art import clean_transparent_rgb

ROOT = Path(__file__).resolve().parents[2]
MODEL = ROOT / 'Scripts/tools/models/FSRCNN/FSRCNN_x2.pb'
SOURCE = ROOT / 'Assets/Environment/FloatingIslands/Islands_Uncropped_Candidate.png'
OUTPUT = ROOT / 'Assets/Environment/FloatingIslands/Islands_Upscaled_Candidate.png'


def main() -> None:
    source = np.asarray(Image.open(SOURCE).convert('RGBA'))
    rgb = source[:, :, :3]
    alpha = source[:, :, 3]
    model = cv2.dnn_superres.DnnSuperResImpl_create()
    model.readModel(str(MODEL))
    model.setModel('fsrcnn', 2)
    # OpenCV uses BGR. Work on previously defringed RGB, not a green matte.
    bgr = cv2.cvtColor(rgb, cv2.COLOR_RGB2BGR)
    up_rgb = cv2.cvtColor(model.upsample(bgr), cv2.COLOR_BGR2RGB)
    up_alpha = cv2.resize(alpha, (source.shape[1] * 2, source.shape[0] * 2), interpolation=cv2.INTER_LINEAR)
    result = clean_transparent_rgb(np.dstack((up_rgb, up_alpha)))
    Image.fromarray(result, 'RGBA').save(OUTPUT, optimize=True)
    print(f'Saved {OUTPUT.relative_to(ROOT)} ({result.shape[1]}x{result.shape[0]})')


if __name__ == '__main__':
    main()
