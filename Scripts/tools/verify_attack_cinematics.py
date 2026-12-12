#!/usr/bin/env python3
"""Static contracts for combat cinematics; this does not run Godot."""
from pathlib import Path
root = Path(__file__).resolve().parents[2]
scene = (root / 'CombatScene.gd').read_text()
visual = (root / 'Scripts/Managers/CombatVisualController.gd').read_text()
director = (root / 'Scripts/Mutants/AttackDirector.gd').read_text()
composer = (root / 'Scripts/Mutants/AttackVFXComposer.gd').read_text()
movement = (root / 'Scripts/Mutants/MoveChoreography.gd').read_text()
assert '_set_attack_presentation(true, attacker, defender)' in scene
assert 'delivery in ["melee", "leap"]' in scene and '1.22 if is_contact else 1.08' in scene
assert 'combat_camera, "position", focus' in scene and 'combat_camera, "zoom", zoom_target' in scene
assert '_attack_camera_tween.kill()' in scene and '_attack_camera_home_zoom = combat_camera.zoom' in scene
assert 'if combat_camera and not _is_animating_turn and not _presentation_busy:' in scene
assert '"environment_light":true' in composer
assert 'if not bool(command.get("environment_light", false)):' in director
assert 'spread > 0.08 and color.a > best' in director
assert 'environment_light_sampled.emit(Color.WHITE, Vector2.ZERO, 0.0, 0.0)' in director
assert 'director.environment_light_sampled.connect(_relay_environment_light)' in visual
assert 'attack_environment_light.emit(Color.WHITE, Vector2.ZERO, 0.0, 0.0)' in visual
assert 'visual_controller.attack_environment_light.connect(_on_attack_environment_light)' in scene
assert '_attack_light_target = 0.0' in scene and 'PointLight2D.new()' in scene
assert 'BackgroundCanvas/AnimatedBackground' in scene and '_stage.get_node_or_null("ArenaFloor")' in scene
assert '_attack_backdrop_base * shade' in scene and '_attack_floor_base * shade' in scene
assert 'not active' in scene[scene.index('func _set_attack_presentation'):scene.index('func _set_combat_buttons_enabled')]
assert 'stand_off' in visual and 'basis_xform_inv(world_step)' in visual
assert 'if delivery not in ["melee", "leap"]:\n\t\treturn home' in movement
assert 'slot.global_position = home' in director and 'and not contact_sent:' in director
print('PASS: scoped colored-light packets, arena restore, delivery-specific camera and contact movement (static only)')
