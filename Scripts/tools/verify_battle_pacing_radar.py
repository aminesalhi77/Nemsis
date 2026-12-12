#!/usr/bin/env python3
"""Static presentation checks, not a runtime or visual test."""
from pathlib import Path
root = Path(__file__).resolve().parents[2]
scene = (root / 'CombatScene.gd').read_text()
visual = (root / 'Scripts/Managers/CombatVisualController.gd').read_text()
animator = (root / 'CombatSpriteAnimator.gd').read_text()
director = (root / 'Scripts/Mutants/AttackDirector.gd').read_text()
assert 'ATTACK_PLAYBACK_MULTIPLIER: float = 0.85' in visual
assert 'anim.attack_speed_multiplier = ATTACK_PLAYBACK_MULTIPLIER' in visual
assert 'for anim in player_animators:' in visual and 'for anim in enemy_animators:' in visual
assert 'var attack_speed_multiplier: float = 1.0' in animator
assert 'attack_playback_speed() if current_state == STATE_ATTACK else _speed()' in animator
assert 'rig.impact_time() / attack_playback_speed()' in animator
assert 'elapsed + delta * actor.attack_playback_speed()' in director and 'sample(next_time, refresh_effect)' in director
assert 'effect.sample(elapsed)' in director and 'and not contact_sent:' in director
assert scene.count('0.30 / _presentation_scale()).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)') == 2
assert 'return base * (2.0 if is_double_speed else 1.0)' in scene
assert 'radar.size_flags_vertical = Control.SIZE_SHRINK_CENTER' in scene
assert 'gene_chart_dialog.popup_centered(Vector2i(440, 520))' in scene
assert 'explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART' in scene
print('PASS: attack-only battle pacing, shared VFX clock, smoother zoom and compact radar layout (static only)')
