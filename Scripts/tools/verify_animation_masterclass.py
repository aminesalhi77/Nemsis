#!/usr/bin/env python3
"""Offline data and integration checks; not Godot or visual verification."""
import subprocess
import sys
import tempfile
from pathlib import Path
from PIL import Image
root = Path(__file__).resolve().parents[2]
script = root / 'Scripts/Tools/analyze_reference_anims.py'
with tempfile.TemporaryDirectory() as td:
    ref = Path(td) / 'reference'; data = ref / 'data/mutants/specimen_test'; data.mkdir(parents=True)
    (data / 'attack1.xml').write_text('''<Sprite framerate="2"><Composite><Sprite><Frame><Image srcX="0" srcY="0" width="2" height="2"/></Frame><Frame><Image srcX="4" srcY="0" width="2" height="2"/></Frame></Sprite><Key frame="0"/><Key frame="4"/></Composite><Frame delay="1" rep="2"><Tag key="blurX" value="3"/></Frame></Sprite>''')
    (data / 'special.xml').write_text('<Sprite><Frame/></Sprite>')
    (data / 'fx.xml').write_text('<AttackFX><FX type="flash"/></AttackFX><AttackFX><FX type="sprite"/></AttackFX>')
    output=Path(td)/'report.md'
    subprocess.run([sys.executable,str(script),'--reference',str(ref),'--output',str(output)],check=True,capture_output=True)
    report=output.read_text()
    assert '1 specimen directories' in report
    assert '| attack1 | 1 | 3 (' in report and '| 9 (' in report
    assert '| special | 1 |' in report and 'flash: 1' in report and 'sprite: 1' in report
    assert 'Parse errors: 0' in report
scene=(root/'Scenes/combat_scene.tscn').read_text()
assert '[node name="AttackVFXLayer" type="Node2D" parent="."]\nz_index = 5' in scene
controller=(root/'Scripts/Managers/CombatVisualController.gd').read_text()
assert 'attack_vfx_layer.add_child(director)' in controller
director=(root/'Scripts/Mutants/AttackDirector.gd').read_text()
assert 'actor.sample_attack_expression()' in director and 'weapon_trail.call("sample"' in director and 'afterimage.call("sample"' in director
assert 'and not contact_sent:' in director and 'slot.global_position = home' in director
expr=(root/'CombatSpriteAnimator.gd').read_text()
assert 'func _clear_attack_expression()' in expr and 'sprite.texture = alternate' in expr
trail=(root/'Scripts/Mutants/WeaponTrail.gd').read_text()
assert 'Line2D.new()' in trail and 'actor.rig.socket_at(' in trail
for name in ('Slash','Impact'):
    im=Image.open(root/f'Assets/VFX/VFX_{name}.png').convert('RGBA')
    assert im.getchannel('A').getextrema()==(0,255)
    assert im.getpixel((0,0))[3]==0
print('PASS: synthetic reference corpus, scene hooks, attack isolation and transparent VFX (static only)')
