#!/usr/bin/env python3
"""Offline level-two activity guards and alignment model; no Godot runtime."""
from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[2]
s=(root/'Scripts/World/GoldVaultLevel2Activity.gd').read_text()
scene=(root/'Scenes/Buildings/GoldVault.tscn').read_text()
for value in ('_building.current_level == 2 and not _building.is_ghost',
              'GameManager.current_gold', 'GameManager.max_gold_capacity',
              'if ratio > 0.0:', '_soft_pulse', 'start.lerp(control, sweep)',
              'Vector2(666, 89)', 'Vector2(697, 77)',
              'Vector2(382, 361)', 'Vector2(590, 458)', 'Vector2(718, 433)'):
    assert value in s, value
assert 'Level2Activity' in scene and 'GoldVaultLevel2Activity.gd' in scene
# Both ends of each coin reflection stay within the minimum positive reveal.
for (x,y,w,h), endpoints in [((367,318,46,57),((382,361),(389,359))),
                            ((568,415,49,57),((590,458),(596,456))),
                            ((704,398,38,45),((718,433),(725,431)))]:
    for px,py in endpoints:
        assert x <= px < x+w and y+h-h*.35 <= py < y+h
for name in ('GoldVault_Level_02_Empty.png','GoldVault_Level_02_Full.png'):
    im=Image.open(root/'Assets/Buildings/GoldVaultSpace'/name).convert('RGBA')
    assert im.size==(1408,768) and im.getpixel((0,0))[3]==0
assert 'fposmod(_elapsed, 7.0) / 2.1' in s and 'if vent < 1.0:' in s
print('Level 2 activity static/model checks passed; visual/runtime review required.')
