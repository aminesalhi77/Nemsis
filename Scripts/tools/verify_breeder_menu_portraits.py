#!/usr/bin/env python3
"""Static registry and portrait-asset checks; no Godot layout or image review."""
from pathlib import Path
import re
root = Path(__file__).resolve().parents[2]
menu = (root / 'Scripts/UI/BreederSelectionMenu.gd').read_text()
registry = (root / 'Scripts/Mutants/MutantVisuals.gd').read_text()
assert 'MutantVisualRegistry.resolve(identity' in menu
assert 'prefix == "Unrigged"' in menu and 'return null' in menu
assert 'ResourceLoader.exists(path)' in menu and '_portraits[prefix] = portrait' in menu
assert '_slots[index].icon = _portrait_for(mutant)' in menu and 'card.icon = _portrait_for(item)' in menu
assert '"icon_max_width", 48' in menu and '"icon_max_width", 56' in menu
assert 'card.tooltip_text = "UID: " + uid' in menu
assert '_action.disabled = true' in menu
rows = re.findall(r'"([^"]+)": \{"id": "[^"]+", "folder": "([^"]+)", [^\n]*?"master": "([^"]+)"', registry)
assert len(rows) == 16, len(rows)
for name, folder, master in rows:
    assert (root / 'Assets/Mutants' / folder / master).is_file(), name
print(f'PASS: {len(rows)} known portrait sources, shared cache and unknown fallback (static only).')
