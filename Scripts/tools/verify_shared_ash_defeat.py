#!/usr/bin/env python3
"""Offline source and data checks, not a Godot or visual test."""
import json
import re
from pathlib import Path
root = Path(__file__).resolve().parents[2]
rig = (root/'Scripts/Mutants/MutantRig.gd').read_text()
ash = (root/'Scripts/Mutants/RigAshDefeat.gd').read_text()
visuals = (root/'Scripts/Mutants/MutantVisuals.gd').read_text()
controller = (root/'Scripts/Managers/CombatVisualController.gd').read_text()
clip = json.loads((root/'Assets/Mutants/Shared/AshDefeat.json').read_text())
assert (clip['frames'], clip['fps'], clip['loop']) == (48,24,False)
assert [p['frame'] for p in clip['poses']] == [0,5,9,14,48]
assert all(set(p['bones']) <= {'root'} for p in clip['poses'])
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
assert 'preload("res://Assets/Mutants/Shared/AshDefeat.json")' in rig
assert 'preload("res://Scripts/Mutants/RigAshDefeat.gd").new()' in rig
assert '_ash_defeat.setup(master_size)' in rig and '_ash_defeat.sample(age)' in rig
assert '_defeat_canvas_modulates.clear()' in rig and '_ash_defeat.free()' in rig
assert '(child as CanvasItem).visible = bool(saved["visible"])' in rig
assert 'child != _art_layer and child != _crow_surface and child != skeleton' in rig
assert '_crow_defeat.call("sample", "idle" if state == "defeat" else state' in rig
assert 'const COUNT: int = 96' in ash and 'rng.seed = 73921' in ash
assert 'Color(shade, shade, shade, opacity)' in ash
assert 'func present_defeat(' in controller and 'anim.play_animation(CombatSpriteAnimator.STATE_DIE)' in controller
assert 'func wait_for_defeat_presentations(' in controller
entries = re.findall(r'"(\w+)": \{"id": "[^"]*", "folder": "([^"]+)", "rig": "([^"]+)", "motion": "([^"]+)"', visuals)
assert len(entries) >= 17
for name, folder, rig_file, motion_file in entries:
    assert (root/'Assets/Mutants'/folder/rig_file).is_file(), name
    assert (root/'Assets/Mutants'/folder/motion_file).is_file(), name
print(f'PASS: shared registered timeline, scoped ash/restore and {len(entries)} registry rig resources (static only)')
