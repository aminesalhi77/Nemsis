#!/usr/bin/env python3
"""Referee source, skin and scope checks. Offline only, not graphical signoff."""
import hashlib
import json
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
BASE = ROOT/'Assets/Characters/Referee'


def main():
    source=ROOT/'references/referee-approved-separated-master.png'
    assert hashlib.sha256(source.read_bytes()).hexdigest()=='c3e762cb3c185bceae01f7317f28e84dcf699cd260ade35a5a7889e25dc769c1'
    print('PASS: latest approved referee source is archived byte-for-byte unchanged')
    rig=json.loads((BASE/'Referee_Rig.json').read_text())
    clean=Image.open(BASE/'Referee_Clean.png').convert('RGBA')
    composite=Image.new('RGBA',clean.size)
    for name in ['deck','rider','thruster']:
        path=BASE/rig['layers'][name]['texture']
        part=Image.open(path).convert('RGBA')
        composite=Image.alpha_composite(composite,part)
        assert Path(str(path)+'.import').exists()
        a=np.array(part)
        assert a[:16,:,3].max()==a[-16:,:,3].max()==a[:,:16,3].max()==a[:,-16:,3].max()==0
    assert np.array_equal(np.array(clean),np.array(composite))
    a=np.array(clean)
    assert not (((np.minimum(a[:,:,0],a[:,:,2]).astype(int)-a[:,:,1])>40)&(a[:,:,0]>125)&(a[:,:,2]>125)&(a[:,:,3]>20)).any()
    assert not (a[a[:,:,3]==0,:3]).any()
    print('PASS: three transparent padded layers exactly reassemble cleaned master; no opaque magenta fringe')
    for name,spec in rig['layers'].items():
        vertices=np.array(spec['vertices']);tris=np.array(spec['triangles'])
        weights=np.array(list(spec['weights'].values())).T
        assert vertices.shape[1]==2 and tris.shape[1]==3
        assert tris.min()>=0 and tris.max()<len(vertices)
        assert np.allclose(weights.sum(axis=1),1,atol=0.000002)
        assert ((weights>0).sum(axis=1)<=4).all()
        assert (weights>=0).all()
        assert set(spec['weights'])==set(rig['bones'])
        edge_a=vertices[tris[:,1]]-vertices[tris[:,0]]
        edge_b=vertices[tris[:,2]]-vertices[tris[:,0]]
        assert (edge_a[:,0]*edge_b[:,1]-edge_a[:,1]*edge_b[:,0]>0).all()
    rider=rig['layers']['rider']
    for contact in rig['authoring']['boot_contacts']:
        points=np.array(rider['vertices'])
        index=np.argmin(((points-np.array(contact))**2).sum(axis=1))
        assert rider['weights']['deck'][index]==1
    print('PASS: normalized <=four influences, valid triangle winding, deck-locked soles')
    motions=json.loads((BASE/'Referee_Motion.json').read_text())['animations']
    assert set(motions) >= {'watch_idle', 'Shocked', 'Take_Cover', 'Celebrate', 'Enjoying'}
    assert 'watch_idle' in motions
    motion=motions['watch_idle']
    assert motion['loop'] and motion['frames']==96 and motion['fps']==24
    assert motion['poses'][0]['bones']==motion['poses'][-1]['bones']
    for pose in motion['poses']:
        assert set(pose['bones'])=={'root'}|set(rig['bones'])
    for path in [ROOT/'Scripts/Presentation/RefereeRig.gd',ROOT/'Scripts/Presentation/RefereeStudio.gd']:
        code='\n'.join(line.split('#')[0] for line in path.read_text().splitlines())
        for forbidden in ['TurnManager','GameManager','SaveManager','CharacterStats','MutantMoves','AttackDirector','user://','RefereeSheet']:
            assert forbidden not in code,(path,forbidden)
    print('PASS: independent idle-only noncombatant; no combat, ownership or save calls / old sheet consumer')
    print('Run test_referee_rig.gd in Godot; graphical skin/shading/seam/idle review is still required.')


if __name__=='__main__':main()
