#!/usr/bin/env python3
"""Static/model regression checks, not measurements or Godot execution."""
from pathlib import Path
root=Path(__file__).resolve().parents[2]
shop=(root/'Scenes/shop_ui.gd').read_text()
menu=(root/'Scripts/UI/BreederSelectionMenu.gd').read_text()
stage=(root/'Scripts/UI/BreederPreviewStage.gd').read_text()
building=(root/'Scripts/Managers/Building.gd').read_text()
world=(root/'Scripts/Managers/WorldMap.gd').read_text()
def fn(s,name): return s.split('func '+name+'(',1)[1].split('\nfunc ',1)[0]
driver=shop.split('class _RigPreviewDriver',1)[1].split('\nfunc _connect_game_signals',1)[0]
assert 'get_global_rect().intersects(_carousel_view.get_global_rect())' in driver
assert 'if on_screen:\n\t\t\t_ensure_rig()' in driver
assert 'Node.PROCESS_MODE_DISABLED' in driver and 'rig.advance(delta)' in driver
assert 'if not _visible:' in fn(shop,'_on_shop_gold_changed')
assert '_crossed_price(old, value' in shop and '_schedule_refresh()' in fn(shop,'_connect_game_signals')
assert 'buildings_updated.connect(_refresh_cards)' not in shop
assert 'menu_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO' in menu
assert 'menu_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO' in menu
assert 'slot_row.add_child(slot)' in menu and 'stage.add_child(slot)' not in menu
assert 'slot.clip_text = true' in menu and 'card.clip_text = true' in menu
assert 'func _notification(what: int)' in stage and '_position_rigs()' not in fn(stage,'_process')
anchor=fn(building,'_recalculate_sprite_offset')
assert 'image.get_used_rect()' in anchor and '_on_floating_islands() and grows_with_level()' in anchor
assert '"grid_x": grid_position.x' in building and '"size_x": grid_size.x' in building
assert '@export var max_zoom: float = 3.6' in world
# Only affordability crossings need a card rebuild on balance-only updates.
def crossed(a,b,p): return (a<p)!=(b<p)
assert not crossed(1000,1025,600) and crossed(599,600,600) and crossed(600,599,600)
print('PASS: bounded lazy shop previews, refresh thresholds, scrollable menu, visual anchors and zoom contracts (static only).')
