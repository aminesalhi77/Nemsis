#!/usr/bin/env python3
"""Check preview resource tiles and offline bounds, not engine behavior."""
from pathlib import Path
from hashlib import sha256
import json
import numpy as np
from PIL import Image
from prototype_fullres_zoom import SOURCE, TILE, GUTTER, halve_in_strips, padded_tile, visible_tiles
r = Path(__file__).resolve().parents[2]
tile_root = r / 'Assets/Environment/FloatingIslands/Zoom_Tiles_Preview'
meta = json.loads((tile_root / 'manifest.json').read_text())
assert meta['sha256'] == sha256(SOURCE.read_bytes()).hexdigest()
assert [(v['width'],v['height'],v['count']) for v in meta['levels']] == [(4096,4096,64), (2048,2048,16), (1024,1024,4), (512,512,1)]
image = np.asarray(Image.open(SOURCE).convert('RGBA'))
for level in range(4):
    h, w = image.shape[:2]
    for y in range(0, h, TILE):
        for x in range(0, w, TILE):
            with Image.open(tile_root / str(level) / f'{x//TILE}_{y//TILE}.png') as file:
                tile = np.asarray(file.convert('RGBA'))
            assert np.array_equal(tile, padded_tile(image, x, y)), (level, x, y)
    if level < 3:
        image = halve_in_strips(image)
rend = (r / 'Scripts/World/ZoomTilePreviewRenderer.gd').read_text()
preview = (r / 'Scripts/World/ZoomTilePreview.gd').read_text()
world = (r / 'Scripts/Managers/WorldMap.gd').read_text()
assert 'max_visible_tiles: int = 48' in rend and 'needed.size() > maxi(1, max_visible_tiles)' in rend
assert 'ResourceLoader.CACHE_MODE_IGNORE' in rend and 'old.free()' in rend
assert 'region_rect = Rect2(GUTTER, GUTTER, CORE, CORE)' in rend
assert 'Vector2(cell * CORE) * unit' in rend and 'tile.scale = Vector2.ONE * unit' in rend
assert 'ZoomTilePreview' not in world and 'Zoom_Tiles_Preview' not in world
assert 'Renderer.new()' in preview and 'load failures %d' in preview
assert 'quality_degraded: bool = false' in rend and '_sync_tiles(level, needed)' in rend
assert 'for level in range(preferred, LEVEL_COUNT)' in rend
assert '_missing_until[path] = _clock + 3.0' in rend and '_recent_missing(level, needed)' in rend
assert '# Even the coarsest level' in rend and '_clear_tiles()' in rend
for z in (.5, .75, 1, 1.25, 1.5, 1.99, 2, 2.5, 3):
    for cx in range(0, 2049, 256):
        for cy in range(0, 2049, 256):
            level, cells = visible_tiles(z, cx, cy, 2560, 1080)
            assert 0 <= level <= 3 and len(cells) <= 48
print('PASS: 85 preview tile contents/gutters, static cache policy and sampled viewport model (not engine validation)')
