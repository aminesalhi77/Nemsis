#!/usr/bin/env python3
"""Static checks for optional fantasy preview; not an engine or motion test."""
from hashlib import sha256
from pathlib import Path
from PIL import Image
import numpy as np
r = Path(__file__).resolve().parents[2]
asset = r / 'Assets/Environment/Source/FloatingIslands/Fantasy_Space_Selected.png'
assert sha256(asset.read_bytes()).hexdigest() == '82386392ebb0ebc8bcbfed8358a80b63a048fb36dcb66ea94e16cc0424128e5f'
image = np.asarray(Image.open(asset).convert('RGB'))
assert image.shape == (768, 1376, 3)
assert float(image.mean()) < 30
fx = (r / 'Scripts/World/FantasySpaceLife.gd').read_text()
backdrop = (r / 'Scripts/World/FloatingSpaceBackdrop.gd').read_text()
preview = (r / 'Scripts/World/FantasySpacePreview.gd').read_text()
world = (r / 'Scripts/Managers/WorldMap.gd').read_text()
assert 'dust_count: int = 36' in fx and 'refresh_fps: float = 24.0' in fx
assert 'fposmod(_elapsed, 17.0)' in fx and 'draw_circle' in fx and 'draw_line' in fx
assert 'rng.seed = 72914' in fx and 'queue_redraw()' in fx
assert 'extra_space_life: bool = false' in backdrop and 'if extra_space_life:' in backdrop
assert 'atmosphere_texture if atmosphere_texture else BACKGROUND' in backdrop
assert 'background.atmosphere_texture = SELECTED' in preview and 'background.extra_space_life = true' in preview
assert 'FantasySpacePreview' not in world
setup = world.split('func _setup_floating_islands()', 1)[1].split('\nfunc ', 1)[0]
assert 'Fantasy_Space_Selected.png' in world
assert 'backdrop.atmosphere_texture = ISLAND_SPACE' in setup and 'backdrop.extra_space_life = true' in setup
assert setup.index('backdrop.atmosphere_texture = ISLAND_SPACE') < setup.index('add_child(backdrop)')
assert setup.index('backdrop.extra_space_life = true') < setup.index('add_child(backdrop)')
assert 'Zoom_Composite_2x_Alpha_Draft.png' not in world
assert all(x not in fx + preview for x in ('GameManager', 'SaveManager', 'InputEvent'))
print('PASS: dark selected plate, code-driven dust/meteor, live island integration and preview (static only)')
