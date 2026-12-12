#!/usr/bin/env python3
"""Static checks only; does not verify rendered joints or animation quality."""
import json
import subprocess
from motion_files import load_motion
from pathlib import Path
root = Path(__file__).resolve().parents[2]
rel = 'Assets/Mutants/Cheester/Cheester_Motion.json'
current = load_motion(root / rel)
baseline = json.loads(subprocess.check_output(['git', 'show', 'origin/main:' + rel], cwd=root))
rig = json.loads((root / 'Assets/Mutants/Cheester/Cheester_Rig.json').read_text())
idle = current['animations']['idle']
assert idle['frames'] == 72 and idle['fps'] == 12 and idle['loop']
poses = idle['poses']
assert [p['frame'] for p in poses] == [0, 10, 20, 30, 42, 52, 62, 72]
assert poses[0]['bones'] == poses[-1]['bones'] == {}
assert all(set(p['bones']) <= set(rig['parts']) | {'root'} for p in poses)
assert all(not ({'root', 'hip', 'thigh_l', 'thigh_r', 'shin_l', 'shin_r', 'boot_l', 'boot_r'} & set(p['bones'])) for p in poses)
assert max(abs(p['bones'].get('cape', {}).get('angle', 0)) for p in poses) >= 4
assert current['cheester_idle_aura'] is True
for name, clip in baseline['animations'].items():
    if name not in ('idle', 'flex', 'attack_mecha', 'attack_terra', 'attack_terra', 'hurt'):
        assert current['animations'][name] == clip, name
for key in baseline:
    if key not in ('animations', 'cheester_flex_reactor'):
        assert current[key] == baseline[key], key
assert (root / 'Scripts/Mutants/CheesterIdleAura.gd').is_file()
script = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'settings.get("cheester_idle_aura", false)' in script
assert '_cheester_idle_aura.call("deactivate")' in script
assert '_cheester_idle_aura.call("tick", delta, state == "idle")' in script
print('PASS: authored idle cycle, planted leg tracks, scoped aura and unchanged unrelated clips (static only)')
