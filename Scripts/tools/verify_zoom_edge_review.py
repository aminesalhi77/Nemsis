#!/usr/bin/env python3
"""Static guard for the isolated edge comparison; not an engine test."""
from pathlib import Path

root = Path(__file__).resolve().parents[2]
script = (root / 'Scripts/World/ZoomAlignmentReview.gd').read_text()
scene = (root / 'Scenes/Prototype/ZoomAlignmentReview.tscn').read_text()
assert 'ZoomAlignmentReview.gd' in scene
assert 'Zoom_Composite_2x_Alpha_Draft.png' in script
assert 'Zoom_Composite_2x_Defringed_Draft.png' in script
assert 'KEY_E:' in script and 'KEY_T:' in script and 'KEY_B:' in script
assert '_single_art.texture = CLEANED_ART if _cleaned_mode else ART' in script
edge_branch = script.split('KEY_E:', 1)[1].split('KEY_G:', 1)[0]
assert '_tiled_mode = false' in edge_branch and '_tile_renderer._clear_tiles()' in edge_branch
assert 'Original tiled preview' in script
print('PASS: isolated edge toggle and original-only tile labeling present (static only)')
