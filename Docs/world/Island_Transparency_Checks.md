# Island and ship transparency checks

The offline artwork preparation keys bright-green matte to transparency. It
also propagates nearby foreground RGB into eight rings of fully transparent
pixels and removes saturated hidden-green RGB. This reduces green matte colors
being blended into filtered edges; the cleanup does not change the alpha mask.
The original source images are retained and the generated images can be rebuilt
with `Scripts/tools/prepare_floating_island_art.py` (Pillow and NumPy required).

`Scripts/tools/verify_floating_island_transparency.py` checks the uncropped
island candidate and ship for transparent outer canvas edges, strongly green
visible pixels and saturated hidden-green RGB. It checks three representative
interior grass patches remain opaque, and compares the island alpha channel to
the raw keyed source. It does not examine every grass pixel for lost detail or
prove that all edges look correct. Other similar hues, uneven edges, low source
resolution, lighting mismatches, and the portal opening remain visual concerns.

The older `Islands_Draft.png` is clipped at its bottom and is not the uncropped
candidate. It is not suitable for production. The current playable map is not
switched to either image. Before production integration, inspect the candidate
in Godot on PC against dark, bright and contrasting backgrounds at multiple
zoom levels, including all grass and bridges, and review any fringing or holes.
No engine, screenshot or visual rendering test was performed here.
