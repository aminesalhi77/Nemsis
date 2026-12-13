#!/usr/bin/env python3
"""Source and asset checks; UI and purchases are not executed."""
from pathlib import Path
p = Path(__file__).resolve().parents[2]
ui = (p/'Scripts/UI/BreedDnaInventory.gd').read_text()
gm = (p/'GameManager.gd').read_text()
shop = (p/'Scripts/UI/ShopData.gd').read_text()
for suffix in ('01', '10', '50', '100'):
    assert f'breed_dna_{suffix}' in ui and f'breed_dna_{suffix}' in shop
    assert (p/f'Assets/Items/BreedDNA/BreedDNA_{suffix}.png').is_file()
for term in ('selected_item', 'selected_uid', '_item.select(selected_item)', '_mutant.select(selected_mutant)', 'uid in busy.uids', 'use_breed_dna_item', 'get_inventory_count(IDS[index]) <= 0', 'add_icon_item'):
    assert term in ui, term
purchase = gm.split('func purchase_breed_dna_item',1)[1].split('\nfunc ',1)[0]
for term in ('BOOSTER_CARDS', 'numeric_count != floor(numeric_count)', 'premium_gems = previous_gems', 'SaveManager.save_game()'):
    assert term in purchase, term
print('PASS: DNA item selection, purchase validation, locks and icon paths (static only).')
