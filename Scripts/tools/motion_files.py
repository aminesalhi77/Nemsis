"""Read inline and split motion data for static validators; no Godot dependency."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

def load_motion(path):
    data = json.loads(Path(path).read_text())
    clips = dict(data.get('animations', {}))
    for name, uri in data.get('animation_files', {}).items():
        if not uri.startswith('res://') or name in clips:
            raise ValueError(f'Invalid or duplicate animation: {name} {uri}')
        clips[name] = json.loads((ROOT / uri[6:]).read_text())
    data['animations'] = clips
    return data
