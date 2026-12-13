#!/usr/bin/env python3
"""Offline level-1 activity guards and coordinate checks; no Godot runtime."""
from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[2]
s=(root/'Scripts/World/GoldVaultLevel1Activity.gd').read_text()
scene=(root/'Scenes/Buildings/GoldVault.tscn').read_text()
for required in ('_building.current_level == 1 and not _building.is_ghost',
                 'GameManager.current_gold', 'GameManager.max_gold_capacity',
                 'if ratio > 0.0:', '_soft_pulse', 'start.lerp(control, sweep)',
                 'Vector2(590, 458)', 'Vector2(718, 433)'):
    assert required in s, required
assert 'Level1Activity' in scene and 'GoldVaultLevel1Activity.gd' in scene
# Sparkles must lie inside the smallest positive reveal for each pane.
for (x,y,w,h), point in [((568,415,49,57),(590,458)),((704,398,38,45),(718,433))]:
    assert x <= point[0] < x+w and y+h-h*.35 <= point[1] < y+h
for name in ('GoldVault_Level_01_Empty.png','GoldVault_Level_01_Full.png'):
    im=Image.open(root/'Assets/Buildings/GoldVaultSpace'/name).convert('RGBA')
    assert im.size==(1408,768) and im.getpixel((0,0))[3]==0
# Breathing/blinking and a finite 2.4 s sweep with a 5.6 s hold are visual only.
assert 'fposmod(_elapsed, 8.0) / 2.4' in s and 'if sweep < 1.0:' in s
print('Level 1 activity static/model checks passed; visual/runtime review required.')
