#!/usr/bin/env python3
"""Offline image and UI wiring checks; Godot appearance remains untested."""
from pathlib import Path
from PIL import Image
import numpy as np
root=Path(__file__).resolve().parents[2]
base=root/'Assets/UI/Currency'
expected={'Gold_N_Coin.png':(256,256),'Gold_N_Counter.png':(272,91),
 'Gold_N_Button_Normal.png':(285,94),'Gold_N_Button_Pressed.png':(285,94)}
for name,size in expected.items():
 im=Image.open(base/name);assert im.mode=='RGBA' and im.size==size
 assert im.getchannel('A').getextrema()==(0,255)
im=np.array(Image.open(base/'Gold_N_Coin.png')).astype(np.int16)
assert all(im[y,x,3]==0 for x,y in [(0,0),(255,0),(0,255),(255,255)])
r,g,b,a=(im[:,:,i] for i in range(4))
assert (((r-g>30)&(b-g>12)&(a>100)).sum()) < 20, 'visible magenta matte'
assert (a>240).mean()>.65, 'coin is too small or mostly transparent'
ui=(root/'UIManager.gd').read_text()
menu=(root/'Scenes/UI/MainMenu.gd').read_text()
shop=(root/'Scenes/shop_ui.gd').read_text()
card=(root/'Scenes/ShopCard.gd').read_text()
assert '_hud_resource("Gold", "res://Assets/UI/Currency/Gold_N_Coin.png"' in ui
assert 'res://Assets/UI/Currency/Gold_N_Coin.png' in menu
assert 'res://Assets/UI/Currency/Gold_N_Counter.png' in shop
assert 'res://Assets/UI/ShopKit/UI_Counter_Gem.png' in shop
assert 'res://Assets/UI/Currency/Gold_N_Button_Normal.png' in card
assert 'res://Assets/UI/Currency/Gold_N_Button_Pressed.png' in card
assert 'scene_name in ["TownHall", "GoldMine"]' in shop
print('PASS: N coin matte, shop variants and HUD/menu/shop wiring (static only).')
print('Godot rendering, readability at 16px, shop button text and scaling remain untested.')
