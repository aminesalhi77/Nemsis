#!/usr/bin/env python3
"""Quantitative guardrails; cannot replace inspection against varied backgrounds."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / 'Assets/Environment/FloatingIslands'


def verify_keyed(name: str) -> np.ndarray:
    rgba = np.asarray(Image.open(ART / name).convert('RGBA'))
    rgb = rgba[:, :, :3].astype(np.int16)
    alpha = rgba[:, :, 3]
    edge = np.concatenate((alpha[0, :], alpha[-1, :], alpha[:, 0], alpha[:, -1]))
    assert np.count_nonzero(edge) == 0, f'{name}: visible pixels at canvas edge'
    green_excess = rgb[:, :, 1] - np.maximum(rgb[:, :, 0], rgb[:, :, 2])
    # Quantitative safeguards, not a subjective guarantee against every halo.
    saturated = (rgb[:, :, 1] > 150) & (green_excess > 60)
    assert not np.any((alpha > 0) & saturated), f'{name}: visible bright matte green'
    hidden_green = (alpha == 0) & (rgb[:, :, 1] > 120) & (green_excess > 25)
    assert not np.any(hidden_green), f'{name}: green RGB in invisible pixels'
    assert np.any(alpha == 255) and np.any((alpha > 0) & (alpha < 255))
    return rgba


def assert_opaque_samples(rgba: np.ndarray) -> None:
    # Conservative patches within the three grass surfaces in the specific
    # 1244x864 candidate. They do not cover every grass pixel or edge.
    samples = {
        'upper': [(270, 164), (367, 127), (480, 166), (385, 220)],
        'front': [(470, 444), (590, 383), (743, 442), (613, 505)],
        'right': [(795, 330), (895, 275), (1015, 331), (923, 390)],
    }
    for name, polygon in samples.items():
        mask = Image.new('1', (rgba.shape[1], rgba.shape[0]))
        ImageDraw.Draw(mask).polygon(polygon, fill=1)
        values = rgba[:, :, 3][np.asarray(mask, dtype=bool)]
        assert len(values) > 1000 and np.all(values == 255), f'{name}: transparency in sampled grass'


def main() -> None:
    islands = verify_keyed('Islands_Uncropped_Candidate.png')
    verify_keyed('Spaceship.png')
    assert_opaque_samples(islands)
    # The edge-color cleanup must not alter the original key's alpha mask.
    source_path = ROOT / 'Assets/Environment/Source/FloatingIslands/Islands_Uncropped_Candidate.png'
    source = np.asarray(Image.open(source_path).convert('RGB'), dtype=np.float32)
    red, green, blue = source[:, :, 0], source[:, :, 1], source[:, :, 2]
    excess = green - np.maximum(red, blue)
    matte = np.clip((excess - 45.0) / 40.0, 0.0, 1.0) * np.clip((green - 120.0) / 30.0, 0.0, 1.0)
    original_alpha = np.rint((1.0 - matte) * 255.0).astype(np.uint8)
    assert np.array_equal(islands[:, :, 3], original_alpha), 'edge cleanup changed transparency'
    print('PASS: canvas edges, sampled grass, visible matte and hidden RGB (numerical only)')


if __name__ == '__main__':
    main()
