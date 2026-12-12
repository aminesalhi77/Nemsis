#!/usr/bin/env python3
"""Static regression guard; Godot editor parsing still requires PC verification."""
from pathlib import Path
import json
root = Path(__file__).resolve().parents[2]
test = (root / 'Scripts/tests/test_wolfskin_rig.gd').read_text()
assert 'var actor: Variant = load("res://CombatSpriteAnimator.gd").new()' in test
assert 'var actor := CombatSpriteAnimator.new()' not in test
assert test.count('actor.rig.') >= 15
assert 'actor.configure_rig(RIG, MOTION)' in test
assert 'actor.play_attack_presentation("attack_terra")' in test
motion = json.loads((root / 'Assets/Mutants/WolfskinWarden/WolfskinWarden_Motion.json').read_text())
states = set(motion['animations']) | set(motion['animation_files'])
assert {'idle', 'flex', 'hurt', 'defeat', 'attack_terra', 'attack_prism', 'attack_umbra', 'attack_aether'} <= states
print('PASS: Wolfskin test avoids static animator member inference and retains its checks (static only)')
