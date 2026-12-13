#!/usr/bin/env python3
"""Offline geometry and asset checks only; no Godot animation execution."""
from pathlib import Path
from PIL import Image
import numpy as np
root = Path(__file__).resolve().parents[2]
scene = (root/'Scenes/Buildings/Breeder.tscn').read_text()
scientist = (root/'Scripts/World/BreederScientistActivity.gd').read_text()
bubble = (root/'Scripts/World/BreederAbsorptionFX.gd').read_text()
building = (root/'Scripts/World/BreederBuilding.gd').read_text()
assert 'BreederScientistActivity.gd' in scene and 'BreederAbsorptionFX.gd' in scene
assert 'not _building.is_ghost' in scientist and 'not _building.is_ghost' in bubble
for s in (scientist, bubble):
    assert '_sprite.flip_h' in s and '_sprite.offset - Vector2(_sprite.texture.get_size()) * 0.5' in s
    assert 'queue_redraw()' in s and '0.05' in s
assert 'draw_texture_rect(SCIENTIST' in scientist and 'deg_to_rad(1.5)' in scientist
assert 'is_breeding_active' in bubble and 'func is_breeding_active()' in building
assert 'now < int(breeding_state.started_at) + int(breeding_state.duration)' in building
assert '-43.0 + 43.0 * t' in bubble and 'draw_arc(' in bubble
# Independently verify descending screen-space positions and fading bounds.
ys = [-43.0 + 43.0 * t for t in (0.0, .25, .5, .75, 1.0)]
assert ys == sorted(ys) and ys[0] < 0 and ys[-1] == 0
im = np.asarray(Image.open(root/'Assets/Buildings/Breeder/Breeder_Scientist.png').convert('RGBA'))
assert im.shape[0] > im.shape[1] and (im[:,:,3] == 0).any() and (im[:,:,3] == 255).any()
rgb = im[:,:,:3].astype('int16'); alpha = im[:,:,3]
magenta = (alpha > 100) & (rgb[:,:,0]>150) & (rgb[:,:,2]>140) & (rgb[:,:,1]<80) & (rgb[:,:,0]-rgb[:,:,1]>65)
assert magenta.sum() < 15, int(magenta.sum())
print('PASS: scientist alpha and separate, ghost-gated downward bubble/scientist FX wiring (static/model only).')
