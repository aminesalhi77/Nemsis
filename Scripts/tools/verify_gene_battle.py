#!/usr/bin/env python3
"""Static safeguards for gene combat migration; not a Godot/runtime test."""
from pathlib import Path
import re
root=Path(__file__).resolve().parents[2]
def read(p): return (root/p).read_text()
def fn(src, name):
    m=re.search(r'^(?:static )?func '+re.escape(name)+r'\([^)]*\).*?(?=^func |^static func |\Z)',src,re.S|re.M)
    assert m,name
    return m.group()
scene=read('CombatScene.gd'); manager=read('TurnManager.gd'); moves=read('Scripts/Mutants/MutantMoves.gd')
perform=fn(manager,'perform_attack'); execute=fn(manager,'execute_turn'); commit=fn(manager,'commit_attack_impact')
assert 'MutantMoves.find(attacker, selected_attack_id)' in perform
assert 'MutantMoves.first_gene(defender)' in perform
assert 'GeneMatchups.multiplier(attack_gene, defender_gene)' in perform
assert 'attacker.attack' in perform and 'defender.defense' not in perform
assert 'gain_mana' not in perform and 'consume_all_mana' not in perform
assert 'defer_damage_until_impact' in perform and 'defender.take_damage' not in perform
assert 'await attack_impact_committed' in execute
assert commit.index('_pending_impact.clear()') < commit.index('defender.take_damage')
assert 'fighter.genes' in fn(moves,'first_gene')
assert 'gene_chart_button.name = "GeneRadar"' in fn(scene,'_setup_gene_chart')
assert 'GeneRadarView.new()' in fn(scene,'_setup_gene_chart')
assert '_gene_matchup_text(gene, true)' in fn(scene,'_refresh_attack_buttons')
assert '_gene_matchup_text(gene, false)' in fn(scene,'_refresh_attack_buttons')
assert '_pending_attack_id = attack_id' in fn(scene,'_choose_gene_attack')
assert '_execute_combat_step(false)' in fn(scene,'select_enemy_target')
assert '_set_attack_presentation(true, attacker, defender)' in fn(scene,'_on_attack_performed')
assert '_set_attack_presentation(false)' in fn(scene,'_on_attack_performed')
assert 'turn_manager.commit_attack_impact()' in fn(scene,'_on_attack_performed')
assert 'gene_attack_grid.add_child(button)' in fn(scene,'_refresh_attack_buttons')
assert 'mana_bar.visible = false' in scene
print('PASS: named attack wiring, first gene, pending impact, no mana/defense damage, radar and controls (static only)')
