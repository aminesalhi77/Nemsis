#!/usr/bin/env python3
"""Offline fault model including Windows delete-then-rename; not Godot tests."""
from pathlib import Path
from tempfile import TemporaryDirectory
from itertools import product
import json, os

def read(path):
    try:
        data = json.loads(path.read_text())
        n = data.get('save_revision', 0)
        if not isinstance(data, dict) or not isinstance(n, int) or n < 0: return None
        if 'save_revision' in data and not (isinstance(data.get('inventory'), dict) and isinstance(data.get('owned_mutants'), list) and isinstance(data.get('buildings_placed'), list)):
            return None
        return data
    except (OSError, ValueError, AttributeError):
        return None

def chosen(a, b):
    x, y = read(a), read(b)
    if not x and not y: return ''
    if not x: return 'backup'
    if not y: return 'primary'
    if x.get('save_revision', 0)>0 and x.get('save_revision', 0)==y.get('save_revision', 0) and x!=y: return ''
    return 'backup' if y.get('save_revision', 0) > x.get('save_revision', 0) else 'primary'

def choose(a,b):
    name=chosen(a,b)
    return read(a if name=='primary' else b) if name else None

def write_replace(path, payload, fault):
    temp = Path(str(path) + '.tmp')
    if fault == 'before_write': return False
    temp.write_text(json.dumps(payload))
    if fault == 'partial_write':
        temp.write_text('{')
        return False
    if fault == 'before_delete': return False
    # Model the Godot Windows rename implementation: destination may be
    # removed before rename; errors/crashes can occur after its deletion.
    path.unlink(missing_ok=True)
    if fault == 'after_delete': return False
    os.rename(temp, path)
    return True

def save(a,b,new, fault_first, fault_mirror):
    retained=chosen(a,b)
    first=b if retained=='primary' else a
    mirror=a if first==b else b
    if not write_replace(first,new,fault_first):
        return False, None
    # A crash here must recover the first new copy even before mirroring.
    assert choose(a,b)==new
    mirror_ok=write_replace(mirror,new,fault_mirror)
    return True, (first==a or (mirror==a and mirror_ok))

old={'save_revision':3,'larvae':0,'station':'ready','inventory':{},'owned_mutants':[],'buildings_placed':[]}
stale={**old,'save_revision':2}
new={**old,'save_revision':4,'larvae':1,'station':'empty'}
faults=(None,'before_write','partial_write','before_delete','after_delete')
cases=0
for prior in ('equal','primary_only','backup_only','primary_newest','backup_newest'):
    for f1,f2 in product(faults,repeat=2):
        with TemporaryDirectory() as d:
            a,b=Path(d)/'primary.json',Path(d)/'backup.json'
            if prior!='backup_only': a.write_text(json.dumps(stale if prior=='backup_newest' else old))
            if prior!='primary_only': b.write_text(json.dumps(stale if prior=='primary_newest' else old))
            ok, primary_written=save(a,b,new,f1,f2)
            result=choose(a,b)
            assert result==(new if ok else old), (prior,f1,f2,result)
            if ok and primary_written: assert read(a)==new
            assert (result['larvae'],result['station']) in [(0,'ready'),(1,'empty')]
            cases+=1
with TemporaryDirectory() as d:
    a,b=Path(d)/'primary.json',Path(d)/'backup.json'
    a.write_text('{broken'); b.write_text(json.dumps(new))
    assert choose(a,b)==new
    a.write_text(json.dumps({'save_revision':99}))
    assert choose(a,b)==new
    a.write_text(json.dumps({**new, 'larvae': 9}))
    assert choose(a,b) is None
print(f'PASS: {cases} delete-then-rename/claim fault scenarios (Python model, not Godot/power-loss testing).')
